defmodule OpenaiEx.Images.Edit do
  @moduledoc """
  This module provides constructors for OpenAI Image Edit API request structure. The API reference can be found at https://platform.openai.com/docs/api-reference/images/create-edit.
  """
  @api_fields [
    :image,
    :prompt,
    :mask,
    :background,
    :complexity,
    :encrypted_edit_state,
    :frame_count,
    :frame_duration_ms,
    :images,
    :input_fidelity,
    :markup,
    :model,
    :moderation,
    :n,
    :output_compression,
    :output_format,
    :partial_images,
    :previous_request_id,
    :quality,
    :response_format,
    :safety_identifier,
    :size,
    :store,
    :svg,
    :user
  ]

  @doc """
  Creates a new image edit request

  Pass the image to edit in one of these fields:

    * `image` - an uploaded file, or a list of them
    * `images` - a list of `%{image_url: url}` or `%{file_id: id}` references
    * `previous_request_id` - the request ID of a stored edit, to continue from its images

  Example usage:

      iex> OpenaiEx.Images.Edit.new(images: [%{file_id: "file-123"}], prompt: "Add a hat", store: true)
      %{images: [%{file_id: "file-123"}], prompt: "Add a hat", store: true}

      iex> OpenaiEx.Images.Edit.new(previous_request_id: "req_123", prompt: "Make it red")
      %{previous_request_id: "req_123", prompt: "Make it red"}
  """
  def new(args = [_ | _]) do
    args |> Enum.into(%{}) |> new()
  end

  def new(args = %{prompt: _})
      when is_map_key(args, :image) or is_map_key(args, :images) or is_map_key(args, :previous_request_id) do
    args |> Map.take(@api_fields)
  end

  @doc false
  def file_fields() do
    [:image, :markup, :mask]
  end
end
