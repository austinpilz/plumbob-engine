namespace SimsSDL;

public sealed partial class LotRenderer
{
    internal readonly record struct PausedLotKey(
        LotScene Scene, long Revision, long Animation, long Surroundings, SceneViewport View, Vector2 Canvas,
        LotZoom Zoom, bool Live, bool Grid, bool Shadows, bool AntiAlias, bool Smooth, int Terrain, int Characters,
        string? TerrainShader, Vector3 Sun, float NightGlow, bool EnhancedShadows, LotWind Breeze,
        bool Grass, float Wetness, Vector2 Turf);

    internal enum LotPassAction { Draw, Save, Restore }

    internal struct PausedLotHistory
    {
        private PausedLotKey? _previous;
        private bool _saved;

        public LotPassAction Next(PausedLotKey? key)
        {
            if (key is not { } current || _previous is not { } previous ||
                !ReferenceEquals(current.Scene, previous.Scene) || current != previous)
            {
                _previous = key;
                _saved = false;
                return LotPassAction.Draw;
            }
            return _saved ? LotPassAction.Restore : LotPassAction.Save;
        }

        public void MarkSaved() => _saved = true;
    }

    private PausedLotHistory _pausedLot;
    private GPUTexture? _pausedColor;
    private GPUTexture? _pausedDepth;

    private PausedLotKey? PausedView(SceneViewport view, Vector2 canvas)
    {
        if (Speed != 0 || IsZoomInterpolating || AmbientDebug != 0 || Scene is not { ViewingBasement: false } scene ||
            !SuppressVanillaLightingActive || ClientPlugins is not { } plugins ||
            _placementBuffer is not null || _upperPlacementBuffer is not null || _floorBrushBuffer is not null ||
            _foundationSideBrush is not null || _finishPreview is not null || WallPaintPreview is not null ||
            (ShowsGhost && _placementGhost is not null) || (ShowsBuildCursor && BuildCursor is not null))
            return null;

        float Value(string name, float fallback = 0f) => plugins.Blackboard.GetValueOrDefault(name, fallback);
        if (Value("lighting.active") <= 0.5f || Value("sky.precipitation") > 0f || Value("sky.thunder") > 0f)
            return null;

        bool grass = DrawsGrass(Value("sky.snowPack"));
        return new PausedLotKey(scene, _sceneRevision, _animationSequence, _surroundingsGeneration, view, canvas,
            EffectiveVisualZoom, LiveMode, ShowsPlacement && BuildGridEnabled, ShadowsEnabled,
            AntiAliasedSprites, SmoothSpriteEdges, TerrainDetail, CharacterDetail, plugins.ActiveTerrainShaderPath,
            SunOverride ?? new Vector3(Value("lighting.sunUp", 1f), Value("lighting.sunToward"), Value("lighting.sunRight")),
            Value("lighting.nightGlow"), ShadowsEnabled && Value("lighting.shadows") > 0.01f,
            _wind, grass,
            grass ? Value("sky.wetness") : 0f, grass ? new Vector2(Value("sky.autumnTurf"), Value("sky.springBloom")) : default);
    }

    private void ReleasePausedLot()
    {
        _pausedLot = default;
        Retire(_pausedColor);
        Retire(_pausedDepth);
        _pausedColor = _pausedDepth = null;
    }

    private void CopyPausedLot(nint command, GPUTexture color, GPUTexture depth, bool restore)
    {
        if (restore)
        {
            // EncodeLot normally seeds the plant prefix before the plugin stages append dynamic sprites.
            _currPluginDynSprites.Clear();
            _currPluginDynSprites.AddRange(CollectionsMarshal.AsSpan(_lastPluginDynSprites)[.._lastPlantCount]);
            _grassColorKey = 0;
        }
        else
        {
            _pausedColor ??= GPU.MakeTexture(color.Width, color.Height, color.Format, SDL_GPU_TEXTUREUSAGE_COLOR_TARGET);
            _pausedDepth ??= GPU.MakeTexture(depth.Width, depth.Height, depth.Format, SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET);
        }

        EventProfiler.RecordPass(restore ? "host:restoreLot" : "host:saveLot", (long)color.Width * color.Height);
        nint copy = SDL_BeginGPUCopyPass(command);
        if (copy == 0) throw new SDLError("SDL_BeginGPUCopyPass");
        try
        {
            Copy(color, _pausedColor!);
            Copy(depth, _pausedDepth!);
        }
        finally
        {
            SDL_EndGPUCopyPass(copy);
        }
        if (!restore) _pausedLot.MarkSaved();

        void Copy(GPUTexture target, GPUTexture cached)
        {
            var from = new SDL_GPUTextureLocation { texture = restore ? cached.Handle : target.Handle };
            var to = new SDL_GPUTextureLocation { texture = restore ? target.Handle : cached.Handle };
            SDL_CopyGPUTextureToTexture(copy, in from, in to, (uint)target.Width, (uint)target.Height, 1, false);
        }
    }
}
