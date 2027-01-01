using System.Numerics;

namespace SimsSDL;

internal sealed class StageMicrophone
{
    internal readonly record struct Feeds(Vector2 First, Vector2 Second);
    private const int Rate = SDLAudioPlayer.SampleRate;
    private const int NearWall = Rate * 26 / 1000;
    private const int SideWall = Rate * 40 / 1000;
    private const int Bleachers = Rate * 72 / 1000;
    private const int BackWall = Rate * 116 / 1000;
    private readonly float[] room = new float[BackWall];
    private Feeds speakers;
    private float bass, cone, mid, wet;
    private bool connected;
    private int index;

    internal bool Disconnected => !connected && wet == 0;

    internal void Route(Feeds? pair)
    {
        connected = pair.HasValue;
        if (pair is { } output) speakers = output;
    }

    internal Vector2 Mix(float left, float right, float leftGain, float rightGain)
    {
        var direct = new Vector2(left * leftGain, right * rightGain);
        wet = Math.Clamp(wet + (connected ? 1 : -1) * (100f / Rate), 0, 1);
        if (wet == 0) return direct;
        var input = (left + right) * .5f;
        bass += .028f * (input - bass);
        cone += .49f * (input - bass - cone);
        mid += .16f * (cone - mid);
        var voice = cone + .53f * (cone - mid);
        var near = room[(index + BackWall - NearWall) % BackWall];
        var side = room[(index + BackWall - SideWall) % BackWall];
        var seats = room[(index + BackWall - Bleachers) % BackWall];
        var far = room[index];
        room[index] = cone + .22f * seats + .23f * far;
        if (++index == BackWall) index = 0;
        var first = Limit(1.47f * voice + .40f * near + .24f * seats + .20f * far);
        var second = Limit(1.47f * voice + .38f * side + .21f * seats + .23f * far);
        var stage = .14f * direct + .5f * (first * speakers.First + second * speakers.Second);
        return Vector2.Lerp(direct, stage, wet);
    }

    private static float Limit(float input)
    {
        var peak = Math.Abs(input) - .58f;
        return peak <= 0 ? input : MathF.CopySign(.58f + .26f * peak / (.26f + peak), input);
    }
}
