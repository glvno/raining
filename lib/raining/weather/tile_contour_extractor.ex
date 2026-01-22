defmodule Raining.Weather.TileContourExtractor do
  @moduledoc """
  Extracts rain area contours directly from radar tile images.
  Uses image thresholding and edge detection instead of grid sampling.
  """

  alias Vix.Vips.{Image, Operation}

  @tile_size 256

  @doc """
  Extract precipitation boundary points from a radar tile.
  Returns edge points as {lat, lng, precip} tuples.

  ## Parameters
    - `tile_binary`: Raw PNG bytes of the radar tile
    - `tile_x`: Tile X coordinate
    - `tile_y`: Tile Y coordinate
    - `zoom`: Zoom level

  ## Returns
    - `{:ok, [{lat, lng, 1.0}, ...]}` - List of boundary points
    - `{:error, reason}` - Error during processing
  """
  def extract_boundary_points(tile_binary, tile_x, tile_y, zoom) do
    with {:ok, image} <- Image.new_from_buffer(tile_binary),
         {:ok, mask} <- threshold_precipitation(image),
         {:ok, edges} <- detect_edges(mask),
         {:ok, edge_pixels} <- extract_edge_pixels(edges) do
      points =
        edge_pixels
        |> Enum.map(fn {px, py} ->
          {lat, lng} = pixel_to_latlng(px, py, tile_x, tile_y, zoom)
          {lat, lng, 1.0}
        end)

      {:ok, points}
    end
  end

  # Threshold image on alpha channel - non-zero alpha = precipitation
  defp threshold_precipitation(image) do
    bands = Image.bands(image)

    if bands >= 4 do
      # Extract alpha channel (band 3 for RGBA)
      with {:ok, alpha} <- Operation.extract_band(image, 3) do
        # Threshold: alpha > 10 to filter noise
        Operation.relational_const(alpha, :VIPS_OPERATION_RELATIONAL_MORE, [10])
      end
    else
      # No alpha channel - check for any non-black pixels
      with {:ok, gray} <- Operation.colourspace(image, :VIPS_INTERPRETATION_B_W) do
        Operation.relational_const(gray, :VIPS_OPERATION_RELATIONAL_MORE, [10])
      end
    end
  end

  # Morphological edge detection: mask XOR eroded(mask)
  defp detect_edges(mask) do
    # Create a 3x3 structuring element for erosion
    with {:ok, kernel} <- create_erosion_kernel(),
         {:ok, eroded} <- Operation.morph(mask, kernel, :VIPS_OPERATION_MORPHOLOGY_ERODE) do
      # XOR to get only edge pixels
      Operation.boolean(mask, eroded, :VIPS_OPERATION_BOOLEAN_EOR)
    end
  end

  defp create_erosion_kernel do
    # 3x3 square kernel for erosion
    Image.new_from_list([[255, 255, 255], [255, 255, 255], [255, 255, 255]])
  end

  # Extract coordinates of non-zero pixels from edge image
  defp extract_edge_pixels(edge_image) do
    width = Image.width(edge_image)
    height = Image.height(edge_image)

    with {:ok, data} <- Image.write_to_binary(edge_image) do
      pixels =
        for y <- 0..(height - 1),
            x <- 0..(width - 1),
            byte_at(data, y * width + x) > 0,
            # Subsample aggressively - every 8th edge pixel on a grid
            rem(x, 8) == 0,
            rem(y, 8) == 0 do
          {x, y}
        end

      {:ok, pixels}
    end
  end

  defp byte_at(binary, index) when index >= 0 and index < byte_size(binary) do
    :binary.at(binary, index)
  end

  defp byte_at(_binary, _index), do: 0

  # Convert pixel coordinates to lat/lng
  defp pixel_to_latlng(px, py, tile_x, tile_y, zoom) do
    n = :math.pow(2, zoom)

    # Longitude from pixel X
    lng = (tile_x + px / @tile_size) / n * 360.0 - 180.0

    # Latitude from pixel Y (inverse Mercator)
    lat_rad = :math.atan(:math.sinh(:math.pi() * (1 - 2 * (tile_y + py / @tile_size) / n)))
    lat = lat_rad * 180.0 / :math.pi()

    {lat, lng}
  end
end
