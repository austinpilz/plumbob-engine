using System.Text.Json;
using SimsEngine.Formats;

namespace SimsSimulation;

internal sealed class PlayerProblem(string detail, string playerMessage, Exception? inner = null)
    : InvalidOperationException(detail, inner)
{
    internal string PlayerMessage { get; } = playerMessage;

    internal static string? Explain(Exception error) => error switch
    {
        PlayerProblem problem => problem.PlayerMessage,
        FileNotFoundException or DirectoryNotFoundException => "A game or save file is missing. Check the game folder and your saves.",
        PathTooLongException => "The file path is too long. Try a folder with a shorter path.",
        UnauthorizedAccessException => "Check that Plumbob Engine can read your game and write to your saves folder.",
        IOException io when OperatingSystem.IsWindows() && (io.HResult & 0xffff) is 32 or 33 =>
            "Another program is using a file. Close it and try again.",
        IOException io when (OperatingSystem.IsWindows() ? (io.HResult & 0xffff) is 39 or 112 : io.HResult == 28) =>
            "There’s no space left on the drive. Free some space and try again.",
        InvalidDataException or ResourceFormatException or EndOfStreamException or JsonException or FormatException =>
            "A game or save file couldn’t be read. Check your installation and backups.",
        IOException => "Check that your saves folder is available and there’s enough free space.",
        OutOfMemoryException => "There wasn’t enough memory. Close other programs before trying again.",
        _ => null
    };
}
