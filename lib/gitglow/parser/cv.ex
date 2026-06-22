defmodule Gitglow.Parser.CV do
  @moduledoc """
  Extracts plain text from an uploaded CV PDF using Poppler's `pdftotext`.

  Poppler must be available on the host (`brew install poppler` /
  `apt install poppler-utils`).
  """

  require Logger

  @doc """
  Extracts text from the PDF at `pdf_path`.

  Returns `{:ok, text}` on success or `{:error, reason}` if Poppler is missing
  or the file cannot be parsed.
  """
  @spec extract(Path.t()) :: {:ok, String.t()} | {:error, String.t()}
  def extract(pdf_path) do
    case System.cmd("pdftotext", [pdf_path, "-"], stderr_to_stdout: true) do
      {text, 0} ->
        trimmed = String.trim(text)

        if trimmed == "" do
          {:error, "The PDF contained no extractable text (it may be a scanned image)."}
        else
          {:ok, trimmed}
        end

      {error, code} ->
        Logger.warning("pdftotext failed (exit #{code}): #{error}")
        {:error, "Could not read the PDF. Please upload a valid, text-based CV."}
    end
  rescue
    e in ErlangError ->
      # Raised when the `pdftotext` executable is not installed.
      Logger.error("pdftotext not available: #{inspect(e)}")
      {:error, "PDF parsing is unavailable on this server (Poppler is not installed)."}
  end
end
