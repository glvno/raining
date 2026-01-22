defmodule Raining.Weather.ContourGenerator do
  @moduledoc """
  Generates contour-based precipitation polygons from weather data.
  Uses PostGIS spatial functions to create accurate rain area boundaries.
  """

  alias Raining.Repo
  alias Geo.Point

  @doc """
  Generate rain area polygon from precipitation grid data.

  Takes a grid of precipitation values and user coordinates, returns a polygon
  representing the precipitation area containing the user.

  ## Parameters
    - `precipitation_data`: Map with `:points` (list of {lat, lng, precip_mm}) and `:bounds`
    - `user_lat`: User's latitude
    - `user_lng`: User's longitude
    - `opts`: Options including:
      - `:threshold` - Minimum precipitation in mm (default: 0.1)
      - `:target_percent` - Concave hull target percent (default: 0.35)
      - `:buffer_distance` - Buffer distance in degrees for merging cells (default: 0.05, ~5.5km)
      - `:simplify_tolerance` - Simplification tolerance in degrees (default: 0.01, ~1km)

  ## Returns
    - `{:ok, polygon}` - Geo.Polygon or Geo.MultiPolygon containing the user
    - `{:error, :no_precipitation}` - No precipitation found in grid
    - `{:error, :user_not_in_rain}` - User not within precipitation area

  ## Examples

      iex> precipitation_data = %{
      ...>   points: [{40.9, -87.1, 2.5}, {40.95, -87.05, 1.8}, ...],
      ...>   bounds: {40.5, 41.5, -87.5, -86.5}
      ...> }
      iex> ContourGenerator.generate_polygon(precipitation_data, 40.94, -87.08)
      {:ok, %Geo.Polygon{...}}
  """
  def generate_polygon(precipitation_data, user_lat, user_lng, opts \\ []) do
    threshold = Keyword.get(opts, :threshold, 0.1)
    target_percent = Keyword.get(opts, :target_percent, 0.35)
    buffer_distance = Keyword.get(opts, :buffer_distance, 0.05)
    simplify_tolerance = Keyword.get(opts, :simplify_tolerance, 0.01)

    # Filter to points with significant precipitation
    precip_points =
      precipitation_data.points
      |> Enum.filter(fn {_lat, _lng, precip_mm} -> precip_mm >= threshold end)

    if Enum.empty?(precip_points) do
      {:error, :no_precipitation}
    else
      user_point = %Point{coordinates: {user_lng, user_lat}, srid: 4326}
      hull_opts = %{
        target_percent: target_percent,
        buffer_distance: buffer_distance,
        simplify_tolerance: simplify_tolerance
      }

      case generate_concave_hull(precip_points, user_point, hull_opts) do
        {:ok, polygon} -> {:ok, polygon}
        {:error, _} = error -> error
      end
    end
  end

  # Generate a concave hull polygon from precipitation points.
  # Uses PostGIS ST_ConcaveHull with buffering and simplification to create
  # smooth contours that outline entire weather systems.
  defp generate_concave_hull(precip_points, user_point, opts) do
    # Build point array using ST_MakePoint
    points_sql = build_point_array_sql(precip_points)

    # Build user point coordinates
    %Point{coordinates: {user_lng, user_lat}} = user_point

    %{
      target_percent: target_percent,
      buffer_distance: buffer_distance,
      simplify_tolerance: simplify_tolerance
    } = opts

    # Multi-stage PostGIS processing:
    # 1. Create concave hull with lower target_percent for smoother boundaries
    # 2. Buffer and shrink (morphological close) to merge nearby rain cells
    # 3. Simplify edges to remove jagged boundaries
    query = """
    WITH points AS (
      SELECT ST_Collect(ARRAY[#{points_sql}]) AS geom
    ),
    hull AS (
      SELECT ST_ConcaveHull(geom, $1) AS geom FROM points
    ),
    buffered AS (
      SELECT ST_Buffer(ST_Buffer(geom, $4), -$4 * 0.5) AS geom FROM hull
    ),
    simplified AS (
      SELECT ST_SimplifyPreserveTopology(geom, $5) AS geom FROM buffered
    )
    SELECT
      ST_AsEWKB(simplified.geom) AS polygon,
      ST_Contains(simplified.geom, ST_SetSRID(ST_MakePoint($2, $3), 4326)) AS contains_user
    FROM simplified
    """

    case Repo.query(query, [target_percent, user_lng, user_lat, buffer_distance, simplify_tolerance]) do
      {:ok, %{rows: [[polygon_wkb, true]]}} ->
        {:ok, Geo.WKB.decode!(polygon_wkb)}

      {:ok, %{rows: [[_polygon_wkb, false]]}} ->
        # Retry strategy: increase buffer, then lower target_percent
        retry_with_adjusted_params(precip_points, user_point, opts)

      {:ok, %{rows: []}} ->
        {:error, :no_precipitation}

      {:error, reason} ->
        {:error, reason}
    end
  end

  # Retry with progressively adjusted parameters to include edge users
  defp retry_with_adjusted_params(precip_points, user_point, opts) do
    %{target_percent: target_percent, buffer_distance: buffer_distance} = opts

    # Retry sequence:
    # 1. Increase buffer to 0.08
    # 2. Decrease target_percent to 0.25
    # 3. Increase buffer to 0.12
    # 4. Give up
    cond do
      buffer_distance < 0.08 ->
        generate_concave_hull(precip_points, user_point, %{opts | buffer_distance: 0.08})

      target_percent > 0.25 ->
        generate_concave_hull(precip_points, user_point, %{opts | target_percent: 0.25})

      buffer_distance < 0.12 ->
        generate_concave_hull(precip_points, user_point, %{opts | buffer_distance: 0.12})

      true ->
        {:error, :user_not_in_rain}
    end
  end

  # Build array of ST_MakePoint calls for precipitation points
  defp build_point_array_sql(precip_points) do
    precip_points
    |> Enum.map(fn {lat, lng, _precip_mm} ->
      "ST_SetSRID(ST_MakePoint(#{lng}, #{lat}), 4326)"
    end)
    |> Enum.join(", ")
  end
end
