using SimsSDL.Client;
using SimsSDL.Online;
using SimsTown;

namespace SimsSDL;

// Playing in a town that lives on a server. The game runs exactly as it does alone, on a profile that TownClient
// keeps in step with the server. This file only decides when to take a household, when to give it back, and what
// the player can click meanwhile.
internal sealed partial class LiveController
{
    private static readonly TimeSpan LastSavePatience = TimeSpan.FromSeconds(15);

    private TownClient? _town;
    private TownScreen? _townScreen;
    private IReadOnlyList<TownHousehold> _townHouseholds = [];
    private CancellationTokenSource? _townJoining;
    private (string Profile, int Neighborhood) _townHome;
    private string? _townLotClosing;
    private bool _townBusy, _townPressed;
    // The server has newer files, and the map on screen is older than the files.
    private bool _townFilesStale, _townMapStale;
    private long _townIdleSince;
    private readonly Queue<(string Title, string Message, Action? Then)> _townMessages = new();

    private bool InTown => _town is not null;

    // Joining

    private void OpenTownJoin()
    {
        if (!_daemonMode || InTown) return;
        var last = TownFolder.KnownTowns(Options.DataRoot ?? Workspace).FirstOrDefault();
        Ui.TownJoin = new TownJoinOverlay(Ui.Font, Ui.Device, last is null ? null : new(last.Address, last.PlayerName, last.JoinCode));
    }

    private void HandleTownJoin(TownJoinOverlay.Result result)
    {
        if (result == TownJoinOverlay.Result.None || Ui.TownJoin is not { } window) return;
        PlayUISound("ui_click");
        if (result == TownJoinOverlay.Result.Cancel)
        {
            _townJoining?.Cancel();
            _townJoining = null;
            Ui.TownJoin = null;
            return;
        }
        var entered = window.Entered;
        window.Start();
        var cancel = _townJoining = new CancellationTokenSource();
        var content = Content;
        string dataRoot = Options.DataRoot ?? Workspace;
        _ = Task.Run(async () =>
        {
            try
            {
                var town = await TownClient.Join(dataRoot, entered.Address, entered.Name, entered.Code, TownContentScan.Scan(content, dataRoot), cancel: cancel.Token);
                MainThreadDispatcher.Post(() =>
                {
                    if (_townJoining != cancel || Ui.TownJoin != window) _ = Task.Run(() => town.Leave(TimeSpan.FromSeconds(2)));
                    else EnterTown(town);
                });
            }
            catch (OperationCanceledException) { }
            catch (Exception error)
            {
                var problem = error as TownJoinException;
                AppLog.Warn($"Joining failed: {error.Message} {string.Join("; ", problem?.Details ?? [])}");
                MainThreadDispatcher.Post(() =>
                {
                    if (Ui.TownJoin != window) return;
                    PlayUISound("ui_nhood_error");
                    window.Fail(problem?.Message ?? "Something went wrong while joining. The log has the details.", problem?.Details ?? []);
                });
            }
        });
    }

    private void EnterTown(TownClient town)
    {
        _townJoining = null;
        _townHome = (Options.Profile, _currentNeighborhood);
        CopySettings(Options.Profile, town.Folder.ProfileId);
        _town = town;
        town.StatusChanged += () => OnTown(town, UpdateTownScreen);
        town.TownChanged += () => OnTown(town, () => _townFilesStale = true);
        town.ChatReceived += line => OnTown(town, () => _townScreen?.Chat.Add(line));
        town.Noticed += text => OnTown(town, () => TownNotice(text));
        town.ClaimLost += (message, copy) => OnTown(town, () => LoseTownHousehold(message, copy));
        town.Closed += reason => OnTown(town, () => _townMessages.Enqueue(("Disconnected", reason, SaveAndLeaveTown)));
        OpenProfile(town.Folder.ProfileId, neighborhood: 1);
        _townScreen = new TownScreen(Ui.Font, Ui.Device);
        _townScreen.Chat.AddHistory(town.ChatBacklog);
        TownNotice($"Welcome to {town.ServerName}. Choose a household to play it.");
        if (town.RescuedLastSession is { } copy)
            _townMessages.Enqueue(("Recovered Save", $"The server couldn’t use your last save from here, so it was copied to {copy}. You can drop that folder onto your own neighborhood screen to play it.", null));
        UpdateTownScreen();
    }

    private void OnTown(TownClient town, Action action) => MainThreadDispatcher.Post(() => { if (_town == town) action(); });

    // Volume and other preferences live in each profile. A player expects theirs to come along.
    private void CopySettings(string from, string to)
    {
        try
        {
            string dataRoot = Options.DataRoot ?? Workspace;
            var source = Path.Combine(SimulationHost.ProfileDirectory(dataRoot, from), "Settings");
            var target = Path.Combine(SimulationHost.ProfileDirectory(dataRoot, to), "Settings");
            if (!Directory.Exists(source)) return;
            Directory.CreateDirectory(target);
            foreach (var file in Directory.EnumerateFiles(source))
                if (Path.GetFileName(file) is not ("current-neighborhood.txt" or "deleted-neighborhoods.json")) File.Copy(file, Path.Combine(target, Path.GetFileName(file)), overwrite: true);
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException) { AppLog.Warn($"Couldn't copy settings: {error.Message}"); }
    }

    // Starts the simulation again on another profile, the same way changing mods does.
    private void OpenProfile(string profile, int neighborhood)
    {
        _neighborhoodLoadGeneration++;
        StopFrontendAudio();
        _audio?.Close();
        _audio = null;
        if (Bridge is { } old)
        {
            Bridge = null;
            _bridgeConnected = false;
            _daemonWarmedUp = false;
            old.Stop(save: false);
            _ = Task.Run(() => old.WaitForExit(5));
        }
        CancelPendingDaemonContinuations(new OperationCanceledException());
        _loadingNeighborhood = _editingNeighborhood = _openingNeighborhoodLot = _switchingLot = false;
        _activeNeighborhoodDialog = null;
        _pendingNeighborhood = null;
        Options.Profile = profile;
        Options.Neighborhood = _currentNeighborhood = neighborhood;
        NeighborhoodExport.InvalidateCache();
        Ui = new LiveUI(Content);
        LoadPlayOptions();
        ResolvePluginTrust(Options.DataRoot ?? Workspace, allowInteractivePrompt: false);
        StartWarmDaemon();
    }

    // Leaving

    private void ConfirmLeaveTown()
    {
        if (_town is not { } town) return;
        var others = town.Players.Count(player => player.Id != town.PlayerId && !player.Away);
        PresentLocalConfirmation(town.ServerName,
            $"{(others == 0 ? "Nobody else is here" : others == 1 ? "1 other player is here" : $"{others} other players are here")}. Leave the server and go back to your own neighborhoods?",
            "Leave", "Stay", response: code => { if (code == 0) LeaveTown(); });
    }

    private void SaveAndLeaveTown()
    {
        if (HasActiveLot && !LotSaveDisabled) SendSaveRequest(_ => LeaveTown());
        else LeaveTown();
    }

    private void LeaveTown()
    {
        if (_town is not { } town) return;
        ForgetTown();
        OpenProfile(_townHome.Profile, _townHome.Neighborhood);
        _ = Task.Run(() => town.Leave(LastSavePatience));
    }

    private void ForgetTown()
    {
        _town = null;
        _townScreen = null;
        Ui.Town = null;
        _townHouseholds = [];
        _townLotClosing = null;
        _townBusy = _townFilesStale = _townMapStale = false;
        _townMessages.Clear();
    }

    private void LeaveTownOnExit()
    {
        _townJoining?.Cancel();
        if (_town is not { } town) return;
        ForgetTown();
        // Anything that doesn't make it stays on this computer and is sent the next time the player joins.
        Task.Run(() => town.Leave(LastSavePatience)).Wait(LastSavePatience + TimeSpan.FromSeconds(5));
    }

    // Households

    private void SelectTownHouse(int house, OriginalNeighborhoodOverlay map)
    {
        if (_town is not { } town || _townBusy) return;
        if (town.Claims.FirstOrDefault(claim => claim.PlayerId != town.PlayerId && claim.Lots.Contains(house)) is { } taken)
        {
            RefuseInTown($"{taken.PlayerName} is playing this household.");
            return;
        }
        if (_townHouseholds.FirstOrDefault(household => household.House == house) is not { } chosen)
        {
            RefuseInTown("Nobody lives there. In a shared town you can only open a household’s own lot.");
            return;
        }

        _townBusy = true;
        var mode = map.Mode;
        var progress = PresentLocalProgress(chosen.Name.Length > 0 ? chosen.Name : "Household", "Getting the household ready…");
        _ = Task.Run(async () =>
        {
            ClaimReply reply;
            try { reply = await town.TakeHousehold(chosen.Family); }
            catch (Exception error)
            {
                AppLog.Warn($"Taking household {chosen.Family} failed: {error}");
                reply = new ClaimReply("", false, 0, chosen.Family, 0, [], "The household couldn’t be opened. Try again in a moment.");
            }
            OnTown(town, () =>
            {
                CloseTownProgress(progress);
                if (!reply.Ok)
                {
                    _townBusy = false;
                    RefuseInTown(reply.Reason ?? "That household can’t be opened right now.");
                    return;
                }
                // The files on disk just changed, so the simulation has to read the town again before opening the lot.
                NeighborhoodExport.InvalidateCache();
                ReloadNeighborhood(edit: null, mode: mode, forceReload: true,
                    completion: () =>
                    {
                        _townBusy = false;
                        _townIdleSince = Environment.TickCount64;
                        OpenNeighborhoodHouse(house, createHousehold: false);
                    },
                    failure: () =>
                    {
                        _townBusy = false;
                        ReturnTownHousehold();
                    });
            });
        });
    }

    private void CloseTownProgress(OriginalDialogOverlay? progress)
    {
        if (progress is null || !ReferenceEquals(Ui.GameDialog, progress)) return;
        Ui.GameDialog = null;
        _localDialogToken = null;
        _localDialogResponse = null;
    }

    private void ReturnTownHousehold()
    {
        if (_town is not { } town) return;
        _ = Task.Run(async () =>
        {
            string? problem;
            try { problem = await town.ReturnHousehold(); }
            catch (OperationCanceledException) { return; }
            OnTown(town, () =>
            {
                if (problem is not null) TownNotice("Your save is safe on this computer and will be sent as soon as possible. " + problem);
                _townFilesStale = _townMapStale = true;
            });
        });
    }

    private void LoseTownHousehold(string message, string? copy)
    {
        var where = copy is null ? "Nothing was unsaved." : $"Your version is saved in {copy}. You can drop that folder onto your own neighborhood screen to play it.";
        _townMessages.Enqueue(("Household Released", $"{message} {where}", () =>
        {
            if (HasActiveLot) ReturnToNeighborhood(saving: !LotSaveDisabled);
            _townFilesStale = true;
        }));
    }

    /// <summary>Returns true when a trip has to wait for the server, or can't happen.</summary>
    private bool HoldTripForTown(int house)
    {
        if (_town is not { } town || house <= 0) return false;
        if (_townBusy) return true;
        if (town.Rules.IsLotBusy(house))
        {
            RefuseInTown("Someone is there right now. Choose a different lot.");
            return true;
        }
        if (town.Rules.AllowsTravelTo(house)) return false;
        _townBusy = true;
        _ = Task.Run(async () =>
        {
            var reply = await town.TakeVacationLot(house);
            OnTown(town, () =>
            {
                _townBusy = false;
                if (reply.Ok) RespondToNeighborhood(house);
                else RefuseInTown(reply.Reason ?? "That lot can’t be visited right now.");
            });
        });
        return true;
    }

    /// <summary>Returns true for buttons that work differently, or not at all, in a shared town.</summary>
    private bool TownBannerAction(BannerAction action)
    {
        // Another map would replace the one that's about to open the household, and leave it reserved for nobody.
        if (_townBusy) return true;
        switch (action)
        {
            case BannerAction.Neighborhoods:
                ConfirmLeaveTown();
                return true;
            case BannerAction.Mods:
                RefuseInTown("Everyone here needs the same content. Leave the server before changing yours.");
                return true;
            case BannerAction.Rezone or BannerAction.Bulldoze or BannerAction.ImportFamily or BannerAction.SelectFamily:
                RefuseInTown("This town is shared, so its lots and families can only be changed by whoever runs the server.");
                return true;
            default:
                return false;
        }
    }

    private void TownNotice(string text) => _townScreen?.Chat.AddNotice(text);

    private void RefuseInTown(string text)
    {
        PlayUISound("ui_nhood_error");
        TownNotice(text);
    }

    // Keeping the screen current

    private void UpdateTownScreen()
    {
        if (_town is not { } town || _townScreen is not { } screen) return;
        screen.Update(town, _townHouseholds);
    }

    private bool TownMapIdle => Ui.Neighborhood is not null && !Ui.Loading && !_loadingNeighborhood && !_editingNeighborhood && !_openingNeighborhoodLot && !_switchingLot
        && (_currentHouse ?? 0) == 0 && _townLotClosing is null && _activeNeighborhoodDialog is null && Ui.GameDialog is null && _bridgeConnected && !_townBusy;

    private void TownTick()
    {
        if (_town is not { } town) return;
        if (_townScreen is { } screen && Ui.Town != screen) Ui.Town = screen;
        if (_townMessages.Count > 0 && Ui.GameDialog is null && !Ui.Loading && (Ui.Neighborhood is not null || Ui.ShowsLot))
        {
            var (title, message, then) = _townMessages.Dequeue();
            PresentLocalFeedback(title, message, _ => then?.Invoke());
            return;
        }
        if (!TownMapIdle)
        {
            _townIdleSince = Environment.TickCount64;
            return;
        }
        if (town.Claim is not null)
        {
            // Opening the lot failed, so nobody is playing the household that was reserved for it.
            if (Environment.TickCount64 - _townIdleSince > 3000 && town.WaitingFor is null && town.Connection == TownConnection.Online)
            {
                _townIdleSince = Environment.TickCount64;
                ReturnTownHousehold();
            }
            return;
        }
        if (_townFilesStale)
        {
            _townFilesStale = false;
            _ = Task.Run(async () =>
            {
                try
                {
                    if (await town.RefreshMap()) OnTown(town, () => _townMapStale = true);
                }
                catch (OperationCanceledException) { }
            });
            return;
        }
        if (_townMapStale || _townHouseholds.Count == 0)
        {
            var first = _townHouseholds.Count == 0;
            _townHouseholds = town.Folder.Households((byte)Content.Language.Code);
            UpdateTownScreen();
            if (_townMapStale)
            {
                _townMapStale = false;
                NeighborhoodExport.InvalidateCache();
                ReloadNeighborhood(edit: null, mode: Ui.Neighborhood!.Mode, forceReload: true);
            }
            else if (first && _townHouseholds.Count == 0) _townHouseholds = [new TownHousehold(0, 0, 0, "")];
        }
    }

    // Input. The join window is modal. An open chat takes every key, so typing can't build, pause or rotate anything.

    private bool TownOnLot => Ui.Neighborhood is null;
    private bool TownChatVisible => _townScreen is not null && Ui.Town == _townScreen && !Ui.Loading && (Ui.Neighborhood is not null || Ui.ShowsLot);
    private bool TownTyping => Ui.TownJoin is not null || TownChatVisible && _townScreen!.Chat.Open;

    private bool TownKey(Key key, ushort modifiers)
    {
        bool shortcut = (modifiers & (SDL_KMOD_CTRL | SDL_KMOD_GUI)) != 0, shift = (modifiers & SDL_KMOD_SHIFT) != 0;
        if (Ui.TownJoin is { } join && Ui.GameDialog is null)
        {
            HandleTownJoin(join.Press(key, shift, shortcut));
            return true;
        }
        if (!TownChatVisible || HasBlockingDialog || Ui.HelpVisible) return false;
        var chat = _townScreen!.Chat;
        if (chat.Open)
        {
            if (chat.Press(key, shift, shortcut) is { } text) _ = _town?.Say(text);
            return true;
        }
        if (key is not Key.Character { Value: "t" or "T" } || shortcut || (modifiers & SDL_KMOD_ALT) != 0 || AcceptsText || Ui.Album.Visible || PrimaryGesture) return false;
        chat.Show(byKey: true);
        return true;
    }

    private bool TownText(string text)
    {
        if (Ui.TownJoin is { } join && Ui.GameDialog is null) join.Insert(text);
        else if (TownChatVisible && !HasBlockingDialog && _townScreen!.Chat.Open) _townScreen.Chat.Insert(text);
        else return false;
        return true;
    }

    private bool TownWheel(float notches)
    {
        if (Ui.TownJoin is not null) return true;
        if (!TownChatVisible || !_townScreen!.Chat.Open || Pointer is not { } at || !_townScreen.Chat.Covers(OverlayLocal(at), OverlayLogicalCanvas, TownOnLot)) return false;
        _townScreen.Chat.Scroll(notches > 0 ? 3 : -3);
        return true;
    }

    private bool TownPress(CGPoint point, bool shift)
    {
        if (HasBlockingDialog) return false;
        if (Ui.TownJoin is { } join) join.PointerDown(OverlayLocal(point), OverlayLogicalCanvas, shift);
        else if (!TownChatVisible || !_townScreen!.Chat.PointerDown(OverlayLocal(point), OverlayLogicalCanvas, TownOnLot, shift)) return false;
        return _townPressed = true;
    }

    private bool TownHover(CGPoint point, CGSize canvas)
    {
        if (Ui.TownJoin is { } join && !HasBlockingDialog)
        {
            _canvas = canvas;
            join.PointerMoved(OverlayLocal(point), OverlayLogicalCanvas);
            return true;
        }
        if (!TownChatVisible || !_townScreen!.Chat.Dragging) return false;
        _townScreen.Chat.Drag(OverlayLocal(point), OverlayLogicalCanvas, TownOnLot, release: false);
        return true;
    }

    private bool TownRelease(CGPoint point)
    {
        if (!_townPressed) return false;
        _townPressed = false;
        if (Ui.TownJoin is { } join) HandleTownJoin(join.PointerUp(OverlayLocal(point), OverlayLogicalCanvas));
        else if (_townScreen?.Chat is { Dragging: true } chat) chat.Drag(OverlayLocal(point), OverlayLogicalCanvas, TownOnLot, release: true);
        return true;
    }
}
