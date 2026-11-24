// Canal Muerto / Dead Channel — Modular Core Engine (Base Game 2.x)
module DeadChannel

import Codeware.Localization.*
import Codeware.UI.*

// ---------------------------------------------------------------------------
// Delay Callbacks & Data Containers
// ---------------------------------------------------------------------------

public class DeadChannelMappinData extends MappinScriptData {}

public class DeadChannelTickCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.OnTick();
        }
    }
}

public class DeadChannelSpeechStep {
    public let eventName: CName;
    public let speakerTag: CName;
    public let speakerName: CName;
    public let lineType: scnDialogLineType;
    public let fallbackDuration: Float;
}

public class DeadChannelSequenceCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;
    public let nextIndex: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.AdvanceSpeechSequence(this.token, this.nextIndex);
        }
    }
}

public class DeadChannelSpeechSubtitleCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;
    public let nextPageIndex: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.AdvanceSpeechSubtitlePage(this.token, this.nextPageIndex);
        }
    }
}

public class DeadChannelSpeechSubtitleReassertCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;
    public let expectedCruid: CRUID;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.ReassertActiveSpeechSubtitleIfNeeded(this.token, this.expectedCruid);
        }
    }
}

public class DeadChannelDelayedItemCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let itemTdbId: TweakDBID;
    public let amount: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.ExecuteDelayedItemGrant(this.itemTdbId, this.amount);
        }
    }
}

public class DeadChannelTeleportPrewarmCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;
    public let destPos: Vector4;
    public let destYaw: Float;
    public let destLocation: Int32;
    public let postActionId: Int32;
    public let attempt: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.ProcessTeleportPrewarm(this.token, this.destPos, this.destYaw, this.destLocation, this.postActionId, this.attempt);
        }
    }
}

public class DeadChannelWorldMapTrackCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.OnDeferredWorldMapAutoTrack();
        }
    }
}

public class DeadChannelLipSyncCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.OnLipSyncTick(this.token);
        }
    }
}

public class DeadChannelCheckpointCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.ExecuteDelayedCheckpoint();
        }
    }
}

// ---------------------------------------------------------------------------
// Monitor de Sesión Real
// ---------------------------------------------------------------------------

public class DeadChannelSessionService extends ScriptableService {
    private let m_sessionReady: Bool;

    public static func IsSessionReady() -> Bool {
        let svc: ref<DeadChannelSessionService> = GameInstance.GetScriptableServiceContainer().GetService(n"DeadChannel.DeadChannelSessionService") as DeadChannelSessionService;
        return IsDefined(svc) && svc.m_sessionReady;
    }

    private cb func OnLoad() -> Void {
        this.m_sessionReady = false;
        let cbSys: ref<CallbackSystem> = GameInstance.GetCallbackSystem();
        cbSys.RegisterCallback(n"Session/BeforeStart", this, n"OnSessionEvent");
        cbSys.RegisterCallback(n"Session/Start", this, n"OnSessionEvent");
        cbSys.RegisterCallback(n"Session/Ready", this, n"OnSessionEvent");
        cbSys.RegisterCallback(n"Session/BeforeEnd", this, n"OnSessionEvent");
        cbSys.RegisterCallback(n"Session/End", this, n"OnSessionEvent");
    }

    private cb func OnSessionEvent(event: ref<GameSessionEvent>) -> Void {
        if event.IsPreGame() {
            this.m_sessionReady = false;
            return;
        }
        let name: CName = event.GetEventName();
        if Equals(name, n"Session/Ready") {
            this.m_sessionReady = true;
        } else if Equals(name, n"Session/BeforeStart") || Equals(name, n"Session/Start") || Equals(name, n"Session/BeforeEnd") || Equals(name, n"Session/End") {
            this.m_sessionReady = false;
        }
    }
}

// ---------------------------------------------------------------------------
// Sistema Central Modular «Canal Muerto / Dead Channel»
// ---------------------------------------------------------------------------

public class DeadChannelSystem extends ScriptableSystem {
    // Ciclo de sesión y módulos por composición
    public let m_tickScheduled: Bool;
    public let m_spawnGraceEnded: Bool;
    public let m_sessionReadyTicks: Int32;

    public let m_worldLock: ref<DeadChannelWorldLock>;
    public let m_payphones: ref<PayphoneChainController>;
    public let m_hardwire: ref<HardwireDeckSystem>;
    public let m_act00: ref<DeadChannelAct00Handler>;
    public let m_act01: ref<DeadChannelAct01Handler>;
    public let m_act02: ref<DeadChannelAct02Handler>;
    public let m_act03: ref<DeadChannelAct03Handler>;
    public let m_act04: ref<DeadChannelAct04Handler>;

    // Monitor SimStim 440x440 en HUD (Acto II)
    private let m_simStimHud: wref<DeadChannelSimStimHudWidget>;
    private let m_simHudVisible: Bool;
    private let m_simHudMode: CName;
    private let m_simHudHeader: String;
    private let m_simHudBadge: String;
    private let m_simHudStatus: String;
    private let m_simHudDetail: String;
    private let m_simHudSignal: String;
    private let m_simHudAlert: Bool;
    private let m_labForceSimStim: Bool;

    // Cascarones de colisión estática en sectores aislados
    private let m_alleyShellId: EntityID;
    private let m_gridShellId: EntityID;
    private let m_deepGridShellId: EntityID;
    private let m_teleportToken: Int32;

    // Lip-sync facial y seguimiento de mirada para NPCs
    private let m_lipSyncToken: Int32;
    private let m_lipSyncEntityId: EntityID;
    private let m_lipSyncSpeakerTag: CName;
    private let m_lipSyncStepIdx: Int32;
    private let m_lipSyncGestureIdx: Int32;
    private let m_lipSyncRemaining: Float;
    private let m_lookAtSableEvt: ref<LookAtAddEvent>;
    private let m_lookAtVaskoEvt: ref<LookAtAddEvent>;
    private let m_lookAtKogaEvt: ref<LookAtAddEvent>;
    private let m_lookAtMercerEvt: ref<LookAtAddEvent>;
    private let m_lookAtElenaEvt: ref<LookAtAddEvent>;
    private let m_lookAtClaraEvt: ref<LookAtAddEvent>;
    private let m_lookAtMnemosEvt: ref<LookAtAddEvent>;
    private let m_ambientMicroShiftAt: Float;
    private let m_ambientShiftAltAt: Float;

    // Workspots activos por NPC, silla quirúrgica del jugador y Laboratorio CET (v0.3.6)
    private let m_wsAttempts: array<Int32>;
    private let m_wsLastTryAt: array<Float>;
    private let m_wsLastTier: array<Int32>;
    private let m_wsLoggedMounted: array<Bool>;
    private let m_playerChairAnchorId: EntityID;
    private let m_playerInSurgicalChair: Bool;
    private let m_playerChairMountAt: Float;
    private let m_playerChairMountTries: Int32;
    private let m_playerChairLoggedMounted: Bool;
    private let m_playerChairPos: Vector4;
    private let m_playerChairYaw: Float;
    private let m_playerChairTemplate: ResRef;
    private let m_labForceBar: Bool;
    private let m_labForceClinic: Bool;
    private let m_lastVanillaBarSweepAt: Float;
    private let m_barVanillaSuppressed: Bool;
    private let m_lastBarCommCheckAt: Float;
    private let m_clinicVanillaSuppressed: Bool;
    private let m_lastClinicCommCheckAt: Float;
    private let m_mikoshiVaultVariantEnabled: Bool;
    private let m_orbitalStationEnabled: Bool;
    private let m_villaLightingEnabled: Bool;
    private let m_allyCombatStartedAt: Float;
    private let m_allyCombatLastDrawAt: Float;
    private let m_allyCombatDiagLogged: Bool;
    private let m_allyCombatDiag2Logged: Bool;

    // Orquestación de voces y subtítulos
    private let m_speechSteps: array<ref<DeadChannelSpeechStep>>;
    private let m_speechToken: Int32;
    private let m_speechActionOnComplete: Int32;
    private let m_pendingPostSpeechAction: Int32;
    public let m_isPlayingDialogueSequence: Bool;
    private let m_speechAllowManualSkip: Bool;
    private let m_currentSpeechIndex: Int32;
    private let m_speechStepStartedAt: Float;
    private let m_currentPlayingEvent: CName;
    private let m_currentPlayingEntity: EntityID;
    private let m_currentPlayingSpeaker: CName;
    private let m_currentPlayingBackend: Int32;
    private let m_currentPlayingVariant: CName;
    private let m_recentEvtNames: array<CName>;
    private let m_recentEvtEntities: array<EntityID>;
    private let m_recentEvtSpeakers: array<CName>;
    private let m_recentEvtBackends: array<Int32>;
    private let m_recentEvtVariants: array<CName>;
    private let m_speechSkipBlockedUntil: Float;
    private let m_skipHintVisible: Bool;

    private let m_speechSubtitleSeq: Uint64;
    private let m_speechSubtitleToken: Int32;
    private let m_activeSpeechSubtitleCruid: CRUID;
    private let m_hasActiveSpeechSubtitle: Bool;
    private let m_speechSubtitlePages: array<String>;
    private let m_speechSubtitlePageDurs: array<Float>;
    private let m_speechSubtitleSpeakerObj: wref<GameObject>;
    private let m_speechSubtitleSpeakerName: String;
    private let m_speechSubtitleLineType: scnDialogLineType;
    private let m_uiMenuListener: ref<CallbackHandle>;
    private let m_pausedByUiMenu: Bool;
    private let m_isCrtPopupOpen: Bool;
    private let m_crtCloseNarrEvent: CName;
    private let m_crtCloseNarrFact: CName;
    private let m_crtCloseNarrDur: Float;
    private let m_kabukiHubIsAct01: Bool;
    private let m_kabukiHubCanResume: Bool;
    private let m_speechSeqDelayId: DelayID;
    private let m_speechSeqRemaining: Float;
    private let m_speechSeqExpectedDur: Float;
    private let m_speechSeqScheduledSimAt: Float;
    private let m_speechSubDelayId: DelayID;
    private let m_speechSubCurrentPageIdx: Int32;
    private let m_speechSubRemaining: Float;
    private let m_speechSubExpectedDur: Float;
    private let m_speechSubScheduledSimAt: Float;

    // Marcadores y mapa del mundo
    private let m_mappinId: NewMappinID;
    private let m_hasMappin: Bool;
    private let m_isRegisteringMappin: Bool;
    private let m_mappinStageTag: Int32;
    private let m_journalPinSyncedTag: Int32;
    private let m_journalPinSyncedPath: String;
    private let m_journalPinRetryTicks: Int32;
    private let m_mappinTitle: String;
    private let m_mappinDesc: String;
    private let m_activeWorldMap: wref<WorldMapMenuGameController>;
    private let m_activeMapPinCtrl: wref<BaseWorldMapMappinController>;
    private let m_worldMapReady: Bool;

    // Diálogos nativos e interacciones [F]
    private let m_dialogActive: Bool;
    private let m_dialogOwnerTag: CName;
    private let m_dialogSelectedIdx: Int32;
    private let m_dialogOptionIds: array<Int32>;
    private let m_dialogOptionCount: Int32;
    private let m_dialogOpenedAt: Float;
    private let m_lastDialogNavAt: Float;
    private let m_lastDialogReopenAt: Float;
    private let m_dialogHubSeqId: Int32;
    private let m_dialogConfirmArmed: Bool;
    private let m_cachedDialogHubs: DialogChoiceHubs;
    private let m_dialogWidgetCtrl: wref<dialogWidgetGameController>;
    private let m_interactionShown: Bool;
    private let m_interactionKind: Int32;
    private let m_interactionGuardUntil: Float;

    public static func GetInstance(game: GameInstance) -> ref<DeadChannelSystem> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"DeadChannel.DeadChannelSystem") as DeadChannelSystem;
    }

    private final func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
        if !IsDefined(this.m_worldLock) {
            this.m_worldLock = new DeadChannelWorldLock();
        }
        this.m_worldLock.Init(this);
        if !IsDefined(this.m_payphones) {
            this.m_payphones = new PayphoneChainController();
        }
        this.m_payphones.Init(this);
        if !IsDefined(this.m_hardwire) {
            this.m_hardwire = new HardwireDeckSystem();
        }
        this.m_hardwire.Init(this);
        if !IsDefined(this.m_act00) {
            this.m_act00 = new DeadChannelAct00Handler();
        }
        this.m_act00.Init(this);
        if !IsDefined(this.m_act01) {
            this.m_act01 = new DeadChannelAct01Handler();
        }
        this.m_act01.Init(this);
        if !IsDefined(this.m_act02) {
            this.m_act02 = new DeadChannelAct02Handler();
        }
        this.m_act02.Init(this);
        if !IsDefined(this.m_act03) {
            this.m_act03 = new DeadChannelAct03Handler();
        }
        this.m_act03.Init(this);
        if !IsDefined(this.m_act04) {
            this.m_act04 = new DeadChannelAct04Handler();
        }
        this.m_act04.Init(this);
        this.m_simHudVisible = false;
        this.m_simHudMode = n"None";
        this.m_simHudHeader = "SIMSTIM // SABLE-04";
        this.m_simHudBadge = "[COAX 1984]";
        this.m_simHudStatus = "";
        this.m_simHudDetail = "";
        this.m_simHudSignal = "";
        this.m_simHudAlert = false;
        this.m_labForceSimStim = false;

        this.m_alleyShellId = new EntityID();
        this.m_gridShellId = new EntityID();
        this.m_deepGridShellId = new EntityID();
        this.m_teleportToken = 0;

        this.m_lipSyncToken = 0;
        this.m_lipSyncEntityId = new EntityID();
        this.m_lipSyncSpeakerTag = n"None";
        this.m_lipSyncStepIdx = 0;
        this.m_lipSyncGestureIdx = 0;
        this.m_lipSyncRemaining = 0.00;
        this.m_lookAtSableEvt = null;
        this.m_lookAtVaskoEvt = null;
        this.m_lookAtKogaEvt = null;
        this.m_lookAtMercerEvt = null;
        this.m_lookAtElenaEvt = null;
        this.m_lookAtClaraEvt = null;
        this.m_lookAtMnemosEvt = null;
        this.m_ambientMicroShiftAt = 0.00;
        this.m_ambientShiftAltAt = 0.00;
        this.ResetWorkspotTracking();
        this.m_playerChairAnchorId = new EntityID();
        this.m_playerInSurgicalChair = false;
        this.m_playerChairMountAt = -10.00;
        this.m_playerChairMountTries = 0;
        this.m_playerChairLoggedMounted = false;
        this.m_playerChairPos = new Vector4(0.00, 0.00, 0.00, 1.00);
        this.m_playerChairYaw = 0.00;
        this.m_playerChairTemplate = r"dead_channel\\entities\\dc_ws_player_ripper_chair.ent";
        this.m_labForceBar = false;
        this.m_labForceClinic = false;
        this.m_lastVanillaBarSweepAt = -10.00;
        this.m_barVanillaSuppressed = false;
        this.m_lastBarCommCheckAt = -999.00;
        this.m_clinicVanillaSuppressed = false;
        this.m_lastClinicCommCheckAt = -999.00;
        this.m_mikoshiVaultVariantEnabled = false;
        this.m_orbitalStationEnabled = false;
        this.m_villaLightingEnabled = false;

        this.m_tickScheduled = false;
        this.m_spawnGraceEnded = false;
        this.m_sessionReadyTicks = 0;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.m_currentSpeechIndex = 0;
        this.m_speechStepStartedAt = 0.00;
        this.m_currentPlayingEvent = n"None";
        this.m_currentPlayingEntity = new EntityID();
        this.m_currentPlayingSpeaker = n"None";
        this.m_currentPlayingBackend = 0;
        this.m_currentPlayingVariant = n"None";
        ArrayClear(this.m_recentEvtNames);
        ArrayClear(this.m_recentEvtEntities);
        ArrayClear(this.m_recentEvtSpeakers);
        ArrayClear(this.m_recentEvtBackends);
        ArrayClear(this.m_recentEvtVariants);
        this.m_speechSkipBlockedUntil = 0.00;
        this.m_skipHintVisible = false;
        this.m_speechSubtitleSeq = 0ul;
        this.m_speechSubtitleToken = 0;
        this.m_hasActiveSpeechSubtitle = false;
        ArrayClear(this.m_speechSubtitlePages);
        ArrayClear(this.m_speechSubtitlePageDurs);
        this.m_speechSubtitleSpeakerObj = null;
        this.m_speechSubtitleSpeakerName = "";
        this.m_speechSubtitleLineType = scnDialogLineType.Regular;
        this.m_speechSeqDelayId = GetInvalidDelayID();
        this.m_speechSeqRemaining = 0.00;
        this.m_speechSeqExpectedDur = 0.00;
        this.m_speechSeqScheduledSimAt = 0.00;
        this.m_speechSubDelayId = GetInvalidDelayID();
        this.m_speechSubCurrentPageIdx = -1;
        this.m_speechSubRemaining = 0.00;
        this.m_speechSubExpectedDur = 0.00;
        this.m_speechSubScheduledSimAt = 0.00;

        let uiSysBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UI_System);
        if IsDefined(uiSysBB) {
            if IsDefined(this.m_uiMenuListener) {
                uiSysBB.UnregisterListenerBool(GetAllBlackboardDefs().UI_System.IsInMenu, this.m_uiMenuListener);
            }
            this.m_uiMenuListener = uiSysBB.RegisterListenerBool(GetAllBlackboardDefs().UI_System.IsInMenu, this, n"OnUiMenuChanged");
            this.m_pausedByUiMenu = uiSysBB.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu);
        } else {
            this.m_pausedByUiMenu = false;
        }
        this.m_isCrtPopupOpen = false;
        this.m_crtCloseNarrEvent = n"None";
        this.m_crtCloseNarrFact = n"None";
        this.m_crtCloseNarrDur = 0.00;
        this.m_kabukiHubIsAct01 = false;
        this.m_kabukiHubCanResume = false;

        this.m_dialogActive = false;
        this.m_dialogConfirmArmed = false;
        this.m_dialogHubSeqId = -894110;
        ArrayClear(this.m_cachedDialogHubs.choiceHubs);
        this.m_interactionShown = false;
        this.m_interactionKind = 0;
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.m_mappinStageTag = -1;
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;
        this.m_dialogOpenedAt = 0.00;
        this.m_lastDialogNavAt = 0.00;
        this.m_lastDialogReopenAt = 0.00;
        this.m_worldMapReady = false;

        this.ScheduleTick(0.60);
    }

    private func OnDetach() -> Void {
        if IsDefined(this.m_uiMenuListener) {
            let uiSysBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UI_System);
            if IsDefined(uiSysBB) {
                uiSysBB.UnregisterListenerBool(GetAllBlackboardDefs().UI_System.IsInMenu, this.m_uiMenuListener);
            }
            this.m_uiMenuListener = null;
        }
        this.m_pausedByUiMenu = false;
        this.m_isCrtPopupOpen = false;
        this.m_crtCloseNarrEvent = n"None";
        this.m_crtCloseNarrFact = n"None";
        this.m_crtCloseNarrDur = 0.00;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.SetSkipSpeechHintVisible(false);
        this.StopCurrentSpeechAudio();
        this.HideDialogChoices();
        this.HideWorldInteraction();
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.ClearMappin();
        this.m_labForceBar = false;
        this.m_labForceClinic = false;
        this.m_lastVanillaBarSweepAt = -10.00;
        this.m_barVanillaSuppressed = false;
        this.m_lastBarCommCheckAt = -999.00;
        this.m_clinicVanillaSuppressed = false;
        this.m_lastClinicCommCheckAt = -999.00;
        this.m_mikoshiVaultVariantEnabled = false;
        this.m_orbitalStationEnabled = false;
        this.m_villaLightingEnabled = false;
        this.StandPlayerUpFromSurgicalChair();
        this.CleanupAllIsolatedShells();
        if IsDefined(this.m_act00) {
            this.m_act00.CleanupEntities();
        }
        if IsDefined(this.m_act01) {
            this.m_act01.CleanupEntities();
        }
        if IsDefined(this.m_act02) {
            this.m_act02.CleanupEntities();
        }
        if IsDefined(this.m_act03) {
            this.m_act03.CleanupEntities();
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
        }
        this.m_labForceSimStim = false;
        this.HideSimStimHud();
        this.m_lookAtSableEvt = null;
        this.m_lookAtVaskoEvt = null;
        this.m_lookAtKogaEvt = null;
        this.m_lookAtMercerEvt = null;
        this.m_lookAtElenaEvt = null;
        this.m_lookAtClaraEvt = null;
        this.m_lookAtMnemosEvt = null;
        this.m_ambientMicroShiftAt = 0.00;
        this.m_ambientShiftAltAt = 0.00;
        this.ResetWorkspotTracking();
        this.m_playerChairAnchorId = new EntityID();
        this.m_playerInSurgicalChair = false;
        this.m_playerChairMountAt = -10.00;
        this.m_playerChairMountTries = 0;
        this.m_playerChairLoggedMounted = false;
        this.m_playerChairPos = new Vector4(0.00, 0.00, 0.00, 1.00);
        this.m_playerChairYaw = 0.00;
        this.m_playerChairTemplate = r"dead_channel\\entities\\dc_ws_player_ripper_chair.ent";
        ArrayClear(this.m_cachedDialogHubs.choiceHubs);
        this.m_activeWorldMap = null;
        this.m_dialogWidgetCtrl = null;
        this.m_tickScheduled = false;
        this.m_spawnGraceEnded = false;
        this.m_sessionReadyTicks = 0;
        this.m_journalPinSyncedPath = "";
    }

    public final func SetDialogWidgetController(ctrl: wref<dialogWidgetGameController>) -> Void {
        this.m_dialogWidgetCtrl = ctrl;
    }

    public final func ScheduleTick(delaySeconds: Float) -> Void {
        if this.m_tickScheduled {
            return;
        }
        let cb: ref<DeadChannelTickCallback> = new DeadChannelTickCallback();
        cb.system = this;
        this.m_tickScheduled = true;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, delaySeconds, false);
    }

    // --- Utilidades Espaciales, Localización y World Lock ---

    public final func GetLoc(key: CName, fallback: String) -> String {
        if !IsNameValid(key) || Equals(key, n"None") {
            return fallback;
        }
        let txt: String = GetLocalizedTextByKey(key);
        if NotEquals(txt, "") {
            return txt;
        }
        return fallback;
    }

    public final func IsEnglishUi() -> Bool {
        return Equals(this.GetLoc(n"dc_speaker_rime", "Escarcha"), "Rime");
    }

    public final func ComputeDistanceSq(a: Vector4, b: Vector4) -> Float {
        let dx: Float = a.X - b.X;
        let dy: Float = a.Y - b.Y;
        let dz: Float = a.Z - b.Z;
        return dx * dx + dy * dy + dz * dz;
    }

    public final func FindGroundZ(pos: Vector4) -> Float {
        let startPos: Vector4 = new Vector4(pos.X, pos.Y, pos.Z + 1.25, 1.00);
        let endPos: Vector4 = new Vector4(pos.X, pos.Y, pos.Z - 2.00, 1.00);
        let hitResult: TraceResult;
        if GameInstance.GetSpatialQueriesSystem(this.GetGameInstance()).SyncRaycastByCollisionGroup(startPos, endPos, n"Static", hitResult, true, false) && TraceResult.IsValid(hitResult) {
            return hitResult.position.Z;
        }
        return pos.Z;
    }

    public final func FindFloorZNear(pos: Vector4, expectedFloorZ: Float) -> Float {
        let startPos: Vector4 = new Vector4(pos.X, pos.Y, expectedFloorZ + 0.55, 1.00);
        let endPos: Vector4 = new Vector4(pos.X, pos.Y, expectedFloorZ - 0.90, 1.00);
        let hitResult: TraceResult;
        if GameInstance.GetSpatialQueriesSystem(this.GetGameInstance()).SyncRaycastByCollisionGroup(startPos, endPos, n"Static", hitResult, true, false) && TraceResult.IsValid(hitResult) {
            let hz: Float = hitResult.position.Z;
            if hz >= (expectedFloorZ - 0.70) && hz <= (expectedFloorZ + 0.35) {
                return hz;
            }
        }
        return expectedFloorZ;
    }

    public final func HasStaticFloorNear(pos: Vector4, expectedFloorZ: Float, upMargin: Float, downMargin: Float) -> Bool {
        let startPos: Vector4 = new Vector4(pos.X, pos.Y, expectedFloorZ + upMargin, 1.00);
        let endPos: Vector4 = new Vector4(pos.X, pos.Y, expectedFloorZ - downMargin, 1.00);
        let hitResult: TraceResult;
        if GameInstance.GetSpatialQueriesSystem(this.GetGameInstance()).SyncRaycastByCollisionGroup(startPos, endPos, n"Static", hitResult, true, false) && TraceResult.IsValid(hitResult) {
            let hz: Float = hitResult.position.Z;
            return hz >= (expectedFloorZ - downMargin) && hz <= (expectedFloorZ + upMargin);
        }
        return false;
    }

    public final func FindFloorZInRange(pos: Vector4, expectedFloorZ: Float, upMargin: Float, downMargin: Float) -> Float {
        let startPos: Vector4 = new Vector4(pos.X, pos.Y, expectedFloorZ + upMargin, 1.00);
        let endPos: Vector4 = new Vector4(pos.X, pos.Y, expectedFloorZ - downMargin, 1.00);
        let hitResult: TraceResult;
        if GameInstance.GetSpatialQueriesSystem(this.GetGameInstance()).SyncRaycastByCollisionGroup(startPos, endPos, n"Static", hitResult, true, false) && TraceResult.IsValid(hitResult) {
            let hz: Float = hitResult.position.Z;
            if hz >= (expectedFloorZ - downMargin) && hz <= (expectedFloorZ + upMargin) {
                return hz;
            }
        }
        return expectedFloorZ;
    }

    public final func FindWallHitAlongRay(fromPos: Vector4, toPos: Vector4, out hitPos: Vector4) -> Bool {
        let hitResult: TraceResult;
        if GameInstance.GetSpatialQueriesSystem(this.GetGameInstance()).SyncRaycastByCollisionGroup(fromPos, toPos, n"Static", hitResult, true, false) && TraceResult.IsValid(hitResult) {
            hitPos = new Vector4(hitResult.position.X, hitResult.position.Y, hitResult.position.Z, 1.00);
            return true;
        }
        return false;
    }

    public final func GiveItemDelayed(itemTdbId: TweakDBID, amount: Int32, delaySeconds: Float) -> Void {
        if amount <= 0 {
            return;
        }
        let cb: ref<DeadChannelDelayedItemCallback> = new DeadChannelDelayedItemCallback();
        cb.system = this;
        cb.itemTdbId = itemTdbId;
        cb.amount = amount;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, MaxF(0.05, delaySeconds), false);
    }

    public final func ExecuteDelayedItemGrant(itemTdbId: TweakDBID, amount: Int32) -> Void {
        if amount <= 0 {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        if IsDefined(player) && IsDefined(ts) {
            ts.GiveItem(player, ItemID.FromTDBID(itemTdbId), amount);
        }
    }

    public final func ExecuteDelayedCheckpoint() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if this.IsGameplayReady(player) {
            GameInstance.GetAutoSaveSystem(game).RequestCheckpoint();
        }
    }

    public final func RequestDelayedCheckpoint(delaySeconds: Float) -> Void {
        let cb: ref<DeadChannelCheckpointCallback> = new DeadChannelCheckpointCallback();
        cb.system = this;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, MaxF(0.10, delaySeconds), false);
    }

    public final func CompletePhase0AndBeginAct1(inGreyDock: Bool) -> Void {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        if !IsDefined(qs) {
            return;
        }

        if qs.GetFact(n"dc_p0_done") == 0 {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);

            if IsDefined(ts) && IsDefined(player) {
                ts.GiveItem(player, ItemID.FromTDBID(t"Items.money"), 1200);
                this.GiveItemDelayed(t"Items.Preset_Lexington_DeadChannel", 1, 1.15);
            }
            if IsDefined(player) {
                let xpEvt: ref<ExperiencePointsEvent> = new ExperiencePointsEvent();
                xpEvt.amount = 450;
                xpEvt.type = gamedataProficiencyType.Level;
                xpEvt.isDebug = false;
                player.QueueEvent(xpEvt);
            }
            if IsDefined(jm) {
                let p0Pins: array<String> = [
                    "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge/mp_p0_kabuki"
                ];
                this.DeactivateJournalPinList(p0Pins);
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/05_p0_grid_calibrate", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/06_p0_return_kabuki", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/desc_p0_done", "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest", "gameJournalQuest", gameJournalEntryState.Succeeded, inGreyDock ? JournalNotifyOption.DoNotNotify : JournalNotifyOption.Notify);
            }
            this.ClearMappin();
            if !inGreyDock {
                this.ShowRelicBanner(n"dc_banner_p0_complete", "[CANAL MUERTO] Fase 0 completada (+1.200 €$ y «Aguja de Kisaragi»)");
            }
        }

        if qs.GetFact(n"dc_act01_done") == 0 && IsDefined(this.m_act01) {
            if inGreyDock {
                if qs.GetFact(n"dc_act01_stage") < 2 {
                    qs.SetFact(n"dc_act01_stage", 2);
                    if IsDefined(jm) {
                        jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                    }
                    this.ClearMappin();
                    this.m_act01.ActivateObjectiveStage(2, true);
                }
                this.ShowRelicBanner(n"dc_banner_a1_start", "[CANAL MUERTO — ACTO I] Nueva llamada activa en las cabinas de Dársena Gris");
            } else if qs.GetFact(n"dc_act01_stage") < 1 {
                qs.SetFact(n"dc_act01_stage", 1);
                this.m_act01.ActivateObjectiveStage(1, true);
                this.ShowRelicBanner(n"dc_banner_a1_start", "[CANAL MUERTO — ACTO I] Enlace de Dársena Gris abierto en el Archivo 1986-X");
            }
        }

        this.RequestDelayedCheckpoint(3.60);
    }

    public final func IsOffGridActive() -> Bool {
        return IsDefined(this.m_worldLock) && this.m_worldLock.IsOffGridActive();
    }

    public final func GetCurrentLocation() -> Int32 {
        return IsDefined(this.m_worldLock) ? this.m_worldLock.GetLocation() : 0;
    }

    public final func IsOrbitalPrewarmActive() -> Bool {
        return IsDefined(this.m_act03) && this.m_act03.IsOrbitalPrewarmActive();
    }

    public final func GetManagedLocationDisplayName(loc: Int32) -> String {
        let keyName: CName;
        let fallback: String = "";
        switch loc {
            case 1:
                keyName = n"dc_area_loc_1";
                fallback = "GREY DOCK — PAYPHONE ALLEY";
                break;
            case 2:
                keyName = n"dc_area_loc_2";
                fallback = "THE GRID — BUFFER NODE";
                break;
            case 3:
                keyName = n"dc_area_loc_3";
                fallback = "THE BROKEN BEACON";
                break;
            case 4:
                keyName = n"dc_area_loc_4";
                fallback = "GREY DOCK — FREIGHT YARD";
                break;
            case 5:
                keyName = n"dc_area_loc_5";
                fallback = "DR. KOGA'S NERVE CLINIC";
                break;
            case 6:
                keyName = n"dc_area_loc_6";
                fallback = "BACKROOM — COLONEL MERCER";
                break;
            case 7:
                keyName = n"dc_area_loc_7";
                fallback = "SENSORA PYRAMID: CONTROL ROOM";
                break;
            case 8:
                keyName = n"dc_area_loc_8";
                fallback = "SENSORA PYRAMID: SECURITY HALL";
                break;
            case 9:
                keyName = n"dc_area_loc_9";
                fallback = "SENSORA PYRAMID: CRYO VAULT";
                break;
            case 10:
                keyName = n"dc_area_loc_10";
                fallback = "SOLSTICE ORBITAL SPIRE";
                break;
            case 11:
                keyName = n"dc_area_loc_11";
                fallback = "IVORY VILLA";
                break;
            case 12:
                keyName = n"dc_area_loc_12";
                fallback = "THE DEEP GRID";
                break;
            case 13:
                keyName = n"dc_area_loc_13";
                fallback = "THE ASH SHORE";
                break;
            default:
                return "";
        }
        let localized: String = GetLocalizedTextByKey(keyName);
        if StrLen(localized) > 0 && !Equals(localized, NameToString(keyName)) && StrFindFirst(localized, "LocKey#") < 0 {
            return localized;
        }
        return fallback;
    }

    public final func NotifyWirelessBlocked(isQuickhack: Bool) -> Void {
        if IsDefined(this.m_worldLock) {
            this.m_worldLock.NotifyBlockedAction(isQuickhack);
        }
    }

    public final func IsStaticPropAliveOrSpawning(id: EntityID) -> Bool {
        if !EntityID.IsDefined(id) {
            return false;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsManaged(id) {
            return false;
        }
        return ses.IsSpawned(id) || ses.IsSpawning(id);
    }

    public final func SpawnStaticProp(templatePath: ResRef, pos: Vector4, yaw: Float, tagName: CName) -> EntityID {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return new EntityID();
        }
        let spec: ref<StaticEntitySpec> = new StaticEntitySpec();
        spec.templatePath = templatePath;
        spec.position = pos;
        let ang: EulerAngles;
        ang.Yaw = yaw;
        spec.orientation = EulerAngles.ToQuat(ang);
        spec.attached = true;
        spec.tags = [n"DeadChannelProp", tagName];
        return ses.SpawnEntity(spec);
    }

    public final func SpawnStaticPropEx(templatePath: ResRef, appearanceName: CName, pos: Vector4, pitch: Float, yaw: Float, tagName: CName) -> EntityID {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return new EntityID();
        }
        let spec: ref<StaticEntitySpec> = new StaticEntitySpec();
        spec.templatePath = templatePath;
        if IsNameValid(appearanceName) && NotEquals(appearanceName, n"None") {
            spec.appearanceName = appearanceName;
        }
        spec.position = pos;
        let ang: EulerAngles;
        ang.Pitch = pitch;
        ang.Yaw = yaw;
        spec.orientation = EulerAngles.ToQuat(ang);
        spec.attached = true;
        spec.tags = [n"DeadChannelProp", tagName];
        return ses.SpawnEntity(spec);
    }

    public final func RegisterSimStimHud(widget: ref<DeadChannelSimStimHudWidget>) -> Void {
        let cur: ref<DeadChannelSimStimHudWidget> = this.m_simStimHud;
        if IsDefined(cur) && !Equals(cur, widget) {
            cur.ForceHide();
        }
        this.m_simStimHud = widget;
        if IsDefined(widget) {
            if !(this.m_simHudVisible || this.m_labForceSimStim) {
                widget.ForceHide();
                return;
            }
            widget.ApplyState(
                true,
                this.m_simHudMode,
                this.m_simHudHeader,
                this.m_simHudBadge,
                this.m_simHudStatus,
                this.m_simHudDetail,
                this.m_simHudSignal,
                this.m_simHudAlert
            );
        }
    }

    public final func UnregisterSimStimHud(widget: ref<DeadChannelSimStimHudWidget>) -> Void {
        let cur: ref<DeadChannelSimStimHudWidget> = this.m_simStimHud;
        if IsDefined(cur) && Equals(cur, widget) {
            cur.ForceHide();
            this.m_simStimHud = null;
        }
    }

    public final func SetSimStimHudState(
        visible: Bool,
        modeTag: CName,
        headerStr: String,
        badgeStr: String,
        statusStr: String,
        detailStr: String,
        signalStr: String,
        alertMode: Bool
    ) -> Void {
        this.m_simHudVisible = visible;
        this.m_simHudMode = modeTag;
        this.m_simHudHeader = headerStr;
        this.m_simHudBadge = badgeStr;
        this.m_simHudStatus = statusStr;
        this.m_simHudDetail = detailStr;
        this.m_simHudSignal = signalStr;
        this.m_simHudAlert = alertMode;
        if IsDefined(this.m_simStimHud) {
            this.m_simStimHud.ApplyState(
                visible || this.m_labForceSimStim,
                modeTag,
                headerStr,
                badgeStr,
                statusStr,
                detailStr,
                signalStr,
                alertMode
            );
        }
    }

    public final func HideSimStimHud() -> Void {
        this.m_simHudVisible = false;
        if IsDefined(this.m_simStimHud) {
            this.m_simStimHud.ApplyState(
                this.m_labForceSimStim,
                this.m_simHudMode,
                this.m_simHudHeader,
                this.m_simHudBadge,
                this.m_simHudStatus,
                this.m_simHudDetail,
                this.m_simHudSignal,
                this.m_simHudAlert
            );
        }
    }

    public final func AreAllGreyDockShellsSpawned() -> Bool {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        return IsDefined(ses)
            && EntityID.IsDefined(this.m_alleyShellId) && ses.IsSpawned(this.m_alleyShellId);
    }

    public final func IsDynamicNpcAliveOrSpawning(id: EntityID) -> Bool {
        if !EntityID.IsDefined(id) {
            return false;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        return IsDefined(des) && des.IsManaged(id);
    }

    public final func SpawnDynamicNpc(recordId: TweakDBID, pos: Vector4, yaw: Float, tagName: CName, opt appearanceName: CName) -> EntityID {
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsReady() {
            return new EntityID();
        }
        let existingId: EntityID = des.GetTaggedID(tagName);
        if EntityID.IsDefined(existingId) && des.IsManaged(existingId) {
            return existingId;
        }
        let spec: ref<DynamicEntitySpec> = new DynamicEntitySpec();
        spec.recordID = recordId;
        if IsNameValid(appearanceName) {
            spec.appearanceName = appearanceName;
        }
        spec.position = pos;
        let ang: EulerAngles;
        ang.Yaw = yaw;
        spec.orientation = EulerAngles.ToQuat(ang);
        spec.persistState = false;
        spec.persistSpawn = false;
        spec.alwaysSpawned = true;
        spec.spawnInView = true;
        spec.active = true;
        spec.tags = [n"DeadChannelNPC", tagName];
        return des.CreateEntity(spec);
    }

    public final func IsWorkspotAnchorAliveOrSpawning(id: EntityID) -> Bool {
        if !EntityID.IsDefined(id) {
            return false;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        return IsDefined(des) && des.IsManaged(id);
    }

    public final func SpawnWorkspotAnchor(templatePath: ResRef, pos: Vector4, yaw: Float, tagName: CName) -> EntityID {
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsReady() {
            return new EntityID();
        }
        let existingId: EntityID = des.GetTaggedID(tagName);
        if EntityID.IsDefined(existingId) && des.IsManaged(existingId) {
            return existingId;
        }
        let spec: ref<DynamicEntitySpec> = new DynamicEntitySpec();
        spec.templatePath = templatePath;
        spec.position = pos;
        let ang: EulerAngles;
        ang.Yaw = yaw;
        spec.orientation = EulerAngles.ToQuat(ang);
        spec.persistState = false;
        spec.persistSpawn = false;
        spec.alwaysSpawned = true;
        spec.spawnInView = true;
        spec.active = true;
        if Equals(tagName, n"DeadChannelPlayerChairWS") {
            spec.tags = [n"DeadChannelWorkspot", n"DeadChannelPlayerChairWS"];
        } else {
            spec.tags = [n"DeadChannelWorkspot", tagName];
        }
        return des.CreateEntity(spec);
    }

    private final func EnsureWorkspotTrackingReady() -> Void {
        if ArraySize(this.m_wsAttempts) >= 8 {
            return;
        }
        ArrayClear(this.m_wsAttempts);
        ArrayClear(this.m_wsLastTryAt);
        ArrayClear(this.m_wsLastTier);
        ArrayClear(this.m_wsLoggedMounted);
        let i: Int32 = 0;
        while i < 8 {
            ArrayPush(this.m_wsAttempts, 0);
            ArrayPush(this.m_wsLastTryAt, -10.00);
            ArrayPush(this.m_wsLastTier, 0);
            ArrayPush(this.m_wsLoggedMounted, false);
            i += 1;
        }
    }

    public final func ResetWorkspotTracking() -> Void {
        ArrayClear(this.m_wsAttempts);
        this.EnsureWorkspotTrackingReady();
        this.m_allyCombatStartedAt = 0.00;
        this.m_allyCombatLastDrawAt = -10.00;
        this.m_allyCombatDiagLogged = false;
        this.m_allyCombatDiag2Logged = false;
    }

    private final func GetWorkspotSlotIdx(speakerTag: CName) -> Int32 {
        this.EnsureWorkspotTrackingReady();
        if Equals(speakerTag, n"vasko") {
            return 0;
        }
        if Equals(speakerTag, n"sable") {
            return 1;
        }
        if Equals(speakerTag, n"koga") {
            return 2;
        }
        if Equals(speakerTag, n"mercer") || Equals(speakerTag, n"mercer_orbital") {
            return 3;
        }
        if Equals(speakerTag, n"sable_clinic") || Equals(speakerTag, n"sable_orbital") || Equals(speakerTag, n"sable_villa") {
            return 4;
        }
        if Equals(speakerTag, n"elena") || Equals(speakerTag, n"elena_villa") {
            return 5;
        }
        if Equals(speakerTag, n"clara") || Equals(speakerTag, n"clara_shore") {
            return 6;
        }
        if Equals(speakerTag, n"mnemos") || Equals(speakerTag, n"mnemos_bunker") {
            return 7;
        }
        return -1;
    }

    private final func CountCommunityActive(com: ref<CommunityWrapper>) -> Int32 {
        if !IsDefined(com) {
            return -1;
        }
        let ids: array<EntityID> = com.GetActiveEntityIDs();
        return ArraySize(ids);
    }

    private final func CountSpawnerActive(spw: ref<PopulationSpawnerWrapper>) -> Int32 {
        if !IsDefined(spw) {
            return -1;
        }
        let ids: array<EntityID> = spw.GetActiveEntityIDs();
        return ArraySize(ids);
    }

    public final func SetBrokenBeaconVanillaSuppressed(suppress: Bool) -> Void {
        let wss: ref<WorldStateSystem> = GameInstance.GetWorldStateSystem();
        if !IsDefined(wss) || !wss.IsReady() {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let foodRef: NodeRef = CreateNodeRef("#bls_ina_se1_foodshop_01");
        let roadFullRef: NodeRef = CreateNodeRef("$/03_night_city/se1/se1_openworld_prefabL5NEECA/se1_community_prefabEDGYRCI/#bls_ina_se1_roadhouse_com");
        let roadAliasRef: NodeRef = CreateNodeRef("#bls_ina_se1_roadhouse_com");
        let beerRef1: NodeRef = CreateNodeRef("#bls_ina_se1_foodshop_01_beer");
        let beerRef2: NodeRef = CreateNodeRef("#bls_ina_se1_foodshop_01_beer_player");
        let beerRef3: NodeRef = CreateNodeRef("#bls_ina_se1_foodshop_01_beer_hide");
        let beerRef4: NodeRef = CreateNodeRef("$/03_night_city/se1/se1_service_points_prefabPSKJ24I/bls_ina_food_01_prefab5D6SCSY/bls_ina_food_01_openworld_prefabHPL4X2A/bls_ina_se1_foodshop_01_prefab7LVEFSA/#bls_ina_se1_foodshop_01_beer");
        let beerRef5: NodeRef = CreateNodeRef("$/03_night_city/se1/se1_service_points_prefabPSKJ24I/bls_ina_food_01_prefab5D6SCSY/bls_ina_food_01_openworld_prefabHPL4X2A/bls_ina_se1_foodshop_01_prefab7LVEFSA/#bls_ina_se1_foodshop_01_beer_player");
        let beerRef6: NodeRef = CreateNodeRef("$/03_night_city/se1/se1_service_points_prefabPSKJ24I/bls_ina_food_01_prefab5D6SCSY/bls_ina_food_01_openworld_prefabHPL4X2A/bls_ina_se1_foodshop_01_prefab7LVEFSA/#bls_ina_se1_foodshop_01_beer_hide");

        if suppress {
            let wasSuppressed: Bool = this.m_barVanillaSuppressed;
            if wasSuppressed && (nowSim - this.m_lastBarCommCheckAt) < 2.00 {
                return;
            }
            this.m_lastBarCommCheckAt = nowSim;

            let fCom: ref<CommunityWrapper> = wss.GetCommunity(foodRef);
            let fSpw: ref<PopulationSpawnerWrapper> = wss.GetPopulationSpawner(foodRef);
            let rFull: ref<CommunityWrapper> = wss.GetCommunity(roadFullRef);
            let rAlias: ref<CommunityWrapper> = wss.GetCommunity(roadAliasRef);
            let fCnt: Int32 = this.CountCommunityActive(fCom);
            let sCnt: Int32 = this.CountSpawnerActive(fSpw);
            let rFCnt: Int32 = this.CountCommunityActive(rFull);
            let rACnt: Int32 = this.CountCommunityActive(rAlias);
            let needDeactivate: Bool = !wasSuppressed || fCnt > 0 || sCnt > 0 || rFCnt > 0 || rACnt > 0 || (IsDefined(fSpw) && fSpw.IsActive());
            if needDeactivate {
                wss.DeactivateCommunity(foodRef);
                wss.DeactivateCommunity(foodRef, n"bls_ina_se1_foodshop_01");
                wss.DeactivatePopulationSpawner(foodRef);
                wss.DeactivateCommunity(roadFullRef);
                wss.DeactivateCommunity(roadAliasRef);
                wss.ToggleNode(beerRef1, false);
                wss.ToggleNode(beerRef2, false);
                wss.ToggleNode(beerRef3, false);
                wss.ToggleNode(beerRef4, false);
                wss.ToggleNode(beerRef5, false);
                wss.ToggleNode(beerRef6, false);

                let fCntAfter: Int32 = this.CountCommunityActive(fCom);
                let sCntAfter: Int32 = this.CountSpawnerActive(fSpw);
                let rFCntAfter: Int32 = this.CountCommunityActive(rFull);
                let rACntAfter: Int32 = this.CountCommunityActive(rAlias);
                if !wasSuppressed || fCnt > 0 || sCnt > 0 || rFCnt > 0 || rACnt > 0 {
                    FTLog("[DeadChannel][BarComm] Suppress foodCom=" + IntToString(fCntAfter) + " foodSpw=" + IntToString(sCntAfter) + " roadFull=" + IntToString(rFCntAfter) + " roadAlias=" + IntToString(rACntAfter));
                }
            }
            this.m_barVanillaSuppressed = true;
            return;
        }

        if !this.m_barVanillaSuppressed {
            return;
        }
        wss.ResetCommunity(foodRef);
        wss.ResetPopulationSpawner(foodRef);
        wss.ResetCommunity(roadFullRef);
        wss.ResetCommunity(roadAliasRef);
        wss.ToggleNode(beerRef1, true);
        wss.ToggleNode(beerRef2, true);
        wss.ToggleNode(beerRef3, true);
        wss.ToggleNode(beerRef4, true);
        wss.ToggleNode(beerRef5, true);
        wss.ToggleNode(beerRef6, true);
        this.m_barVanillaSuppressed = false;
        this.m_lastBarCommCheckAt = nowSim;
        FTLog("[DeadChannel][BarComm] Restored vanilla Sunset Motel communities");
    }

    public final func SetClinicVanillaSuppressed(suppress: Bool) -> Void {
        let wss: ref<WorldStateSystem> = GameInstance.GetWorldStateSystem();
        if !IsDefined(wss) || !wss.IsReady() {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let clinicRef: NodeRef = CreateNodeRef("#wat_nid_ripperdoc_01");

        if suppress {
            let wasSuppressed: Bool = this.m_clinicVanillaSuppressed;
            if wasSuppressed && (nowSim - this.m_lastClinicCommCheckAt) < 2.00 {
                return;
            }
            this.m_lastClinicCommCheckAt = nowSim;

            let cCom: ref<CommunityWrapper> = wss.GetCommunity(clinicRef);
            let cSpw: ref<PopulationSpawnerWrapper> = wss.GetPopulationSpawner(clinicRef);
            let cCnt: Int32 = this.CountCommunityActive(cCom);
            let sCnt: Int32 = this.CountSpawnerActive(cSpw);
            let needDeactivate: Bool = !wasSuppressed || cCnt > 0 || sCnt > 0 || (IsDefined(cSpw) && cSpw.IsActive());
            if needDeactivate {
                wss.DeactivateCommunity(clinicRef);
                wss.DeactivateCommunity(clinicRef, n"wat_nid_ripperdoc_01");
                wss.DeactivateCommunity(clinicRef, n"sq031_cassious_before_tattoo");
                wss.DeactivateCommunity(clinicRef, n"cassious_assistant");
                wss.DeactivateCommunity(clinicRef, n"cassious_couch");
                wss.DeactivateCommunity(clinicRef, n"cassious_kid");
                wss.DeactivateCommunity(clinicRef, n"cassious_terminal");
                wss.DeactivatePopulationSpawner(clinicRef);

                let cCntAfter: Int32 = this.CountCommunityActive(cCom);
                let sCntAfter: Int32 = this.CountSpawnerActive(cSpw);
                if !wasSuppressed || cCnt > 0 || sCnt > 0 {
                    FTLog("[DeadChannel][ClinicComm] Suppress clinicCom=" + IntToString(cCntAfter) + " clinicSpw=" + IntToString(sCntAfter));
                }
            }
            this.m_clinicVanillaSuppressed = true;
            return;
        }

        if !this.m_clinicVanillaSuppressed {
            return;
        }
        wss.ResetCommunity(clinicRef);
        wss.ResetPopulationSpawner(clinicRef);
        this.m_clinicVanillaSuppressed = false;
        this.m_lastClinicCommCheckAt = nowSim;
        FTLog("[DeadChannel][ClinicComm] Restored vanilla Northside Ripperdoc community");
    }

    public final func SetMikoshiVaultVariantActive(enable: Bool) -> Void {
        let wss: ref<WorldStateSystem> = GameInstance.GetWorldStateSystem();
        if !IsDefined(wss) || !wss.IsReady() {
            return;
        }
        if enable {
            if !this.m_mikoshiVaultVariantEnabled {
                wss.ToggleVariant(CreateNodeRef("#loc_arasaka_tower"), n"mikoshi_port_bottom", true);
                wss.ToggleVariant(CreateNodeRef("$/03_night_city/#c_city_center/corpo_plaza/#loc_arasaka_tower"), n"mikoshi_port_bottom", true);
                this.m_mikoshiVaultVariantEnabled = true;
                FTLog("[DeadChannel][Act2] Enabled prefab variant mikoshi_port_bottom via WorldStateSystem");
            }
            return;
        }
        if !this.m_mikoshiVaultVariantEnabled {
            return;
        }
        wss.ToggleVariant(CreateNodeRef("#loc_arasaka_tower"), n"mikoshi_port_bottom", false);
        wss.ToggleVariant(CreateNodeRef("$/03_night_city/#c_city_center/corpo_plaza/#loc_arasaka_tower"), n"mikoshi_port_bottom", false);
        this.m_mikoshiVaultVariantEnabled = false;
        FTLog("[DeadChannel][Act2] Disabled prefab variant mikoshi_port_bottom via WorldStateSystem");
    }

    public final func SetOrbitalStationActive(enable: Bool) -> Void {
        let wss: ref<WorldStateSystem> = GameInstance.GetWorldStateSystem();
        if !IsDefined(wss) || !wss.IsReady() {
            return;
        }
        if enable {
            if !this.m_orbitalStationEnabled {
                wss.ToggleNode(CreateNodeRef("#loc_q201_space_station"), true);
                wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station"), n"var_q201_space_station", true);
                wss.ToggleVariant(CreateNodeRef("$/03_night_city/se2/#loc_q201_space_station"), n"var_q201_space_station", true);
                wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station_lighting"), n"L_Q201_Corridor_ALL_ON", true);
                wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station_lighting"), n"L_Q201_Earth", true);
                wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station_lighting"), n"L_Q201_Operation_room_day1", true);
                wss.ToggleVariant(CreateNodeRef("$/03_night_city/se2/#loc_q201_space_station/#loc_q201_space_station_lighting"), n"L_Q201_Corridor_ALL_ON", true);
                wss.ToggleVariant(CreateNodeRef("$/03_night_city/se2/#loc_q201_space_station/#loc_q201_space_station_lighting"), n"L_Q201_Earth", true);
                this.m_orbitalStationEnabled = true;
                FTLog("[DeadChannel][Act3] Enabled #loc_q201_space_station + var_q201_space_station via WorldStateSystem");
            }
            return;
        }
        if !this.m_orbitalStationEnabled {
            return;
        }
        wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station_lighting"), n"L_Q201_Corridor_ALL_ON", false);
        wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station_lighting"), n"L_Q201_Earth", false);
        wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station_lighting"), n"L_Q201_Operation_room_day1", false);
        wss.ToggleVariant(CreateNodeRef("$/03_night_city/se2/#loc_q201_space_station/#loc_q201_space_station_lighting"), n"L_Q201_Corridor_ALL_ON", false);
        wss.ToggleVariant(CreateNodeRef("$/03_night_city/se2/#loc_q201_space_station/#loc_q201_space_station_lighting"), n"L_Q201_Earth", false);
        wss.ToggleVariant(CreateNodeRef("#loc_q201_space_station"), n"var_q201_space_station", false);
        wss.ToggleVariant(CreateNodeRef("$/03_night_city/se2/#loc_q201_space_station"), n"var_q201_space_station", false);
        wss.ToggleNode(CreateNodeRef("#loc_q201_space_station"), false);
        this.m_orbitalStationEnabled = false;
        FTLog("[DeadChannel][Act3] Disabled #loc_q201_space_station + var_q201_space_station via WorldStateSystem");
    }

    public final func SetVillaMarfilLightingActive(enable: Bool) -> Void {
        let wss: ref<WorldStateSystem> = GameInstance.GetWorldStateSystem();
        if !IsDefined(wss) || !wss.IsReady() {
            return;
        }
        if enable {
            if !this.m_villaLightingEnabled {
                wss.DeactivateCommunity(CreateNodeRef("#sq026_com_hiromi"));
                wss.DeactivateCommunity(CreateNodeRef("#sq026_com_combat_penthouse"));
                this.m_villaLightingEnabled = true;
                FTLog("[DeadChannel][Act3] Suppressed vanilla sq026 penthouse communities for Villa Marfil (Z=323.25)");
            }
            return;
        }
        if !this.m_villaLightingEnabled {
            return;
        }
        wss.ResetCommunity(CreateNodeRef("#sq026_com_hiromi"));
        wss.ResetCommunity(CreateNodeRef("#sq026_com_combat_penthouse"));
        this.m_villaLightingEnabled = false;
        FTLog("[DeadChannel][Act3] Restored vanilla sq026 penthouse community state via ResetCommunity");
    }

    public final func ClearConflictingVanillaBarNpcs(player: ref<PlayerPuppet>, barCenter: Vector4, boothCenter: Vector4) -> Void {
        if !IsDefined(player) || !this.IsGameplayReady(player) {
            return;
        }
        this.SetBrokenBeaconVanillaSuppressed(true);

        let game: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if (nowSim - this.m_lastVanillaBarSweepAt) < 1.50 {
            return;
        }
        this.m_lastVanillaBarSweepAt = nowSim;

        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        let ts: ref<TargetingSystem> = GameInstance.GetTargetingSystem(game);
        if !IsDefined(ts) {
            return;
        }
        let searchQuery: TargetSearchQuery = TSQ_ALL();
        searchQuery.testedSet = TargetingSet.Complete;
        searchQuery.maxDistance = 16.00;
        searchQuery.filterObjectByDistance = true;
        searchQuery.includeSecondaryTargets = false;
        searchQuery.ignoreInstigator = true;
        let targetParts: array<TS_TargetPartInfo>;
        ts.GetTargetParts(player, searchQuery, targetParts);

        let i: Int32 = 0;
        let count: Int32 = ArraySize(targetParts);
        while i < count {
            let comp: wref<TargetingComponent> = TS_TargetPartInfo.GetComponent(targetParts[i]);
            if IsDefined(comp) {
                let otherNpc: ref<NPCPuppet> = comp.GetEntity() as NPCPuppet;
                if IsDefined(otherNpc) && otherNpc.IsAttached() && !otherNpc.IsPlayer() && (!IsDefined(des) || !des.IsManaged(otherNpc.GetEntityID())) {
                    if otherNpc.IsVendor() && this.ComputeDistanceSq(otherNpc.GetWorldPosition(), barCenter) <= 64.00 {
                        otherNpc.DeadChannelDisableVanillaBarActor();
                    }
                }
            }
            i += 1;
        }
    }

    public final func IsObjectInWorkspot(obj: ref<GameObject>) -> Bool {
        if !IsDefined(obj) {
            return false;
        }
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(this.GetGameInstance());
        return IsDefined(ws) && ws.IsActorInWorkspot(obj);
    }

    public final func StopNpcWorkspotById(npcId: EntityID) -> Void {
        if !EntityID.IsDefined(npcId) {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsSpawned(npcId) {
            return;
        }
        let npc: ref<GameObject> = des.GetEntity(npcId) as GameObject;
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(game);
        if IsDefined(npc) && IsDefined(ws) && ws.IsActorInWorkspot(npc) {
            ws.SendFastExitSignal(npc, new Vector3(0.00, 0.00, 0.00), false, false, true, false);
            let puppet: ref<ScriptedPuppet> = npc as ScriptedPuppet;
            if IsDefined(puppet) {
                AIActionHelper.ClearWorkspotCommand(puppet, true);
            }
            ws.StopNpcInWorkspot(npc);
            ws.StopInDevice(npc);
        }
    }

    public final func EnsureNpcInWorkspot(npcId: EntityID, anchorId: EntityID, speakerTag: CName) -> Bool {
        if !EntityID.IsDefined(npcId) || !EntityID.IsDefined(anchorId) {
            return false;
        }
        let game: GameInstance = this.GetGameInstance();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsSpawned(npcId) || !des.IsSpawned(anchorId) {
            return false;
        }
        let npc: ref<NPCPuppet> = des.GetEntity(npcId) as NPCPuppet;
        let anchor: ref<GameObject> = des.GetEntity(anchorId) as GameObject;
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(game);
        if !IsDefined(npc) || npc.IsDead() || !IsDefined(anchor) || !IsDefined(ws) {
            return false;
        }

        let slot: Int32 = this.GetWorkspotSlotIdx(speakerTag);
        if ws.IsActorInWorkspot(npc) {
            if slot >= 0 && !this.m_wsLoggedMounted[slot] {
                this.m_wsLoggedMounted[slot] = true;
                FTLog("[DeadChannel][WS] Mounted " + NameToString(speakerTag) + " tier=" + ToString(this.m_wsLastTier[slot]) + " tries=" + ToString(this.m_wsAttempts[slot]));
            }
            return true;
        }

        if slot >= 0 && this.m_wsLoggedMounted[slot] {
            this.m_wsLoggedMounted[slot] = false;
            this.m_wsAttempts[slot] = 0;
            this.m_wsLastTryAt[slot] = -10.00;
        }

        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let tries: Int32 = slot >= 0 ? this.m_wsAttempts[slot] : 0;
        let lastAt: Float = slot >= 0 ? this.m_wsLastTryAt[slot] : -10.00;
        let interval: Float = tries <= 5 ? 0.45 : 3.00;
        if (nowSim - lastAt) < interval {
            return false;
        }

        let tier: Int32 = (tries % 3) + 1;
        if tier == 1 {
            ws.PlayInDeviceSimple(anchor, npc, false, n"workspot", n"None", n"None", 0.00, WorkspotSlidingBehaviour.PlayAtResourcePosition);
        } else if tier == 2 {
            ws.PlayInDevice(anchor, npc, n"lockedCamera", n"workspot", n"None", n"None", 0.00, WorkspotSlidingBehaviour.PlayAtResourcePosition);
        } else {
            ws.PlayNpcInWorkspot(npc, anchor, anchor, n"workspot", n"None", 0.00);
        }

        if slot >= 0 {
            this.m_wsAttempts[slot] = tries + 1;
            this.m_wsLastTryAt[slot] = nowSim;
            this.m_wsLastTier[slot] = tier;
        }
        FTLog("[DeadChannel][WS] Attempt " + NameToString(speakerTag) + " try=" + ToString(tries + 1) + " tier=" + ToString(tier));
        return false;
    }

    public final func SitPlayerInWorkspot(anchorTemplate: ResRef, pos: Vector4, yaw: Float) -> Void {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if this.m_playerInSurgicalChair || EntityID.IsDefined(this.m_playerChairAnchorId) {
            this.StandPlayerUpFromSurgicalChair();
        }
        this.m_playerChairTemplate = anchorTemplate;
        this.m_playerInSurgicalChair = true;
        this.m_playerChairPos = pos;
        this.m_playerChairYaw = yaw;
        this.m_playerChairMountTries = 0;
        this.m_playerChairMountAt = -10.00;
        this.m_playerChairLoggedMounted = false;
        this.m_playerChairAnchorId = this.SpawnWorkspotAnchor(anchorTemplate, pos, yaw, n"DeadChannelPlayerChairWS");
        if IsDefined(player) {
            this.TickPlayerSurgicalChair(player);
        }
    }

    public final func SitPlayerInSurgicalChair(pos: Vector4, yaw: Float) -> Void {
        this.SitPlayerInWorkspot(r"dead_channel\\entities\\dc_ws_player_ripper_chair.ent", pos, yaw);
    }

    public final func SitPlayerInSableBooth(pos: Vector4, yaw: Float) -> Void {
        this.SitPlayerInWorkspot(r"dead_channel\\entities\\dc_ws_player_sable_booth.ent", pos, yaw);
    }

    public final func StandPlayerUpFromSurgicalChair() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(game);
        let wasSeated: Bool = this.m_playerInSurgicalChair || EntityID.IsDefined(this.m_playerChairAnchorId) || (IsDefined(player) && IsDefined(ws) && ws.IsActorInWorkspot(player));
        this.m_playerInSurgicalChair = false;
        this.m_playerChairMountTries = 0;
        this.m_playerChairLoggedMounted = false;
        if IsDefined(player) && IsDefined(ws) && ws.IsActorInWorkspot(player) {
            ws.SendFastExitSignal(player, new Vector3(0.00, 0.00, 0.00), false, true, true, false);
            ws.StopInDevice(player);
            FTLog("[DeadChannel][WS] Unmounted player seat workspot");
        }
        if wasSeated {
            this.m_interactionGuardUntil = EngineTime.ToFloat(GameInstance.GetSimTime(game)) + 0.75;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            des.DeleteTagged(n"DeadChannelPlayerChairWS");
        }
        this.m_playerChairAnchorId = new EntityID();
    }

    public final func IsPlayerInSurgicalChair() -> Bool {
        if this.m_playerInSurgicalChair {
            return true;
        }
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(game);
        return IsDefined(player) && EntityID.IsDefined(this.m_playerChairAnchorId) && IsDefined(ws) && ws.IsActorInWorkspot(player);
    }

    public final func TickPlayerSurgicalChair(player: ref<PlayerPuppet>) -> Void {
        if !this.m_playerInSurgicalChair || !IsDefined(player) {
            return;
        }
        if this.ComputeDistanceSq(player.GetWorldPosition(), this.m_playerChairPos) > 64.00 {
            this.StandPlayerUpFromSurgicalChair();
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(game);
        if !IsDefined(des) || !des.IsReady() || !IsDefined(ws) {
            return;
        }
        if !this.IsWorkspotAnchorAliveOrSpawning(this.m_playerChairAnchorId) {
            this.m_playerChairAnchorId = this.SpawnWorkspotAnchor(this.m_playerChairTemplate, this.m_playerChairPos, this.m_playerChairYaw, n"DeadChannelPlayerChairWS");
        }
        if ws.IsActorInWorkspot(player) {
            if !this.m_playerChairLoggedMounted {
                this.m_playerChairLoggedMounted = true;
                FTLog("[DeadChannel][WS] Mounted player surgical chair tries=" + ToString(this.m_playerChairMountTries));
            }
            return;
        }
        if !EntityID.IsDefined(this.m_playerChairAnchorId) || !des.IsSpawned(this.m_playerChairAnchorId) {
            return;
        }
        let anchor: ref<GameObject> = des.GetEntity(this.m_playerChairAnchorId) as GameObject;
        if !IsDefined(anchor) {
            return;
        }
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let interval: Float = this.m_playerChairMountTries <= 8 ? 0.25 : 1.50;
        if (nowSim - this.m_playerChairMountAt) < interval {
            return;
        }
        let tier: Int32 = (this.m_playerChairMountTries % 2) + 1;
        if tier == 1 {
            ws.PlayInDeviceSimple(anchor, player, true, n"workspot", n"None", n"None", 0.45, WorkspotSlidingBehaviour.PlayAtResourcePosition);
        } else {
            ws.PlayInDevice(anchor, player, n"unlockedCamera", n"workspot", n"None", n"None", 0.45, WorkspotSlidingBehaviour.PlayAtResourcePosition);
        }
        this.m_playerChairMountTries += 1;
        this.m_playerChairMountAt = nowSim;
        FTLog("[DeadChannel][WS] Attempt player chair try=" + ToString(this.m_playerChairMountTries) + " tier=" + ToString(tier));
    }

    public final func MakeNpcHostile(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(npc) || !IsDefined(player) || npc.IsDead() {
            return;
        }
        NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Combat);
        let attAgent: ref<AttitudeAgent> = npc.GetAttitudeAgent();
        if IsDefined(attAgent) {
            attAgent.SetAttitudeGroup(n"hostile");
            attAgent.SetAttitudeTowards(player.GetAttitudeAgent(), EAIAttitude.AIA_Hostile);
        }
        let ttc: ref<TargetTrackerComponent> = npc.GetTargetTrackerComponent();
        if IsDefined(ttc) {
            ttc.AddThreat(player, true, player.GetWorldPosition(), 1.00, 30.00, false);
        }
        let reactComp: ref<ReactionManagerComponent> = npc.GetStimReactionComponent();
        if IsDefined(reactComp) {
            reactComp.TriggerCombat(player);
        }
    }

    public final func MakeNpcPassiveNeutral(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(npc) || !IsDefined(player) || npc.IsDead() {
            return;
        }
        NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Relaxed);
        let attAgent: ref<AttitudeAgent> = npc.GetAttitudeAgent();
        if IsDefined(attAgent) {
            attAgent.SetAttitudeGroup(n"friendly");
            attAgent.SetAttitudeTowards(player.GetAttitudeAgent(), EAIAttitude.AIA_Friendly);
        }
    }

    public final func EnsureNpcImmortal(npcId: EntityID, enable: Bool, sourceTag: CName) -> Void {
        if !EntityID.IsDefined(npcId) {
            return;
        }
        let gms: ref<GodModeSystem> = GameInstance.GetGodModeSystem(this.GetGameInstance());
        if !IsDefined(gms) {
            return;
        }
        if enable {
            gms.AddGodMode(npcId, gameGodModeType.Immortal, sourceTag);
        } else {
            gms.RemoveGodMode(npcId, gameGodModeType.Immortal, sourceTag);
        }
    }

    public final func EnsureNpcsMutualFriendlyById(npcAId: EntityID, npcBId: EntityID) -> Void {
        if !EntityID.IsDefined(npcAId) || !EntityID.IsDefined(npcBId) {
            return;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsSpawned(npcAId) || !des.IsSpawned(npcBId) {
            return;
        }
        let npcA: ref<NPCPuppet> = des.GetEntity(npcAId) as NPCPuppet;
        let npcB: ref<NPCPuppet> = des.GetEntity(npcBId) as NPCPuppet;
        if !IsDefined(npcA) || !IsDefined(npcB) || npcA.IsDead() || npcB.IsDead() {
            return;
        }
        let attA: ref<AttitudeAgent> = npcA.GetAttitudeAgent();
        let attB: ref<AttitudeAgent> = npcB.GetAttitudeAgent();
        if IsDefined(attA) && IsDefined(attB) {
            attA.SetAttitudeTowards(attB, EAIAttitude.AIA_Friendly);
            attB.SetAttitudeTowards(attA, EAIAttitude.AIA_Friendly);
        }
    }

    public final func EngageNpcAsCombatAlly(npcId: EntityID, player: ref<PlayerPuppet>, enemy1Id: EntityID, enemy2Id: EntityID, opt protectNpcId: EntityID) -> Void {
        if !EntityID.IsDefined(npcId) || !IsDefined(player) {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsSpawned(npcId) {
            return;
        }
        let npc: ref<NPCPuppet> = des.GetEntity(npcId) as NPCPuppet;
        if !IsDefined(npc) || npc.IsDead() {
            return;
        }

        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let isFirstTick: Bool = this.m_allyCombatStartedAt <= 0.00;
        if isFirstTick {
            this.m_allyCombatStartedAt = nowSim;
            this.m_allyCombatLastDrawAt = -10.00;
            this.m_allyCombatDiagLogged = false;
            this.m_allyCombatDiag2Logged = false;
        }

        // Salir de inmediato del workspot pasivo y limpiar pose/look-at relajado
        this.StopNpcWorkspotById(npcId);
        this.m_lookAtSableEvt = null;
        AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(npc, n"Relaxed", 0.00);
        this.EnsureNpcImmortal(npc.GetEntityID(), true, n"DeadChannelSableAlly");
        if !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.FollowerDamage") {
            StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.FollowerDamage", npc.GetEntityID());
        }

        // Conservar ReactionPresets.Corpo_Aggressive y árbol de combate estándar (SIN AIFollowerRole)
        let aiComp: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if IsDefined(aiComp) {
            let curRole: ref<AIRole> = aiComp.GetAIRole();
            if IsDefined(curRole) && NotEquals(curRole.GetRoleEnum(), EAIRole.None) {
                AIHumanComponent.SetCurrentRole(npc, new AINoRole());
            }
        }
        if isFirstTick {
            SenseComponent.ResetPreset(npc);
        }

        let sableAtt: ref<AttitudeAgent> = npc.GetAttitudeAgent();
        let playerAtt: ref<AttitudeAgent> = player.GetAttitudeAgent();
        if IsDefined(sableAtt) && IsDefined(playerAtt) {
            if NotEquals(sableAtt.GetAttitudeGroup(), playerAtt.GetAttitudeGroup()) {
                sableAtt.SetAttitudeGroup(playerAtt.GetAttitudeGroup());
            }
            sableAtt.SetAttitudeTowards(playerAtt, EAIAttitude.AIA_Friendly);
            playerAtt.SetAttitudeTowards(sableAtt, EAIAttitude.AIA_Friendly);
        }
        let sableTtc: ref<TargetTrackerComponent> = npc.GetTargetTrackerComponent();

        // Proteger a NPCs neutrales de la escena (ej. Tercera Elena en Villa Marfil)
        let hasProtectNpc: Bool = EntityID.IsDefined(protectNpcId) && des.IsSpawned(protectNpcId);
        if hasProtectNpc {
            let protNpc: ref<NPCPuppet> = des.GetEntity(protectNpcId) as NPCPuppet;
            if IsDefined(protNpc) && !protNpc.IsDead() {
                this.EnsureNpcImmortal(protNpc.GetEntityID(), true, n"DeadChannelStorySafe");
                this.EnsureNpcsMutualFriendlyById(npcId, protectNpcId);
            }
        }

        // Fijar hostilidad mutua y amenaza persistente sobre enemigos vivos
        let enemyIds: array<EntityID> = [enemy1Id, enemy2Id];
        let firstEnemy: ref<NPCPuppet> = null;
        for eid in enemyIds {
            if EntityID.IsDefined(eid) && des.IsSpawned(eid) {
                if hasProtectNpc {
                    this.EnsureNpcsMutualFriendlyById(protectNpcId, eid);
                }
                let enemy: ref<NPCPuppet> = des.GetEntity(eid) as NPCPuppet;
                if IsDefined(enemy) && !enemy.IsDead() && !ScriptedPuppet.IsDefeated(enemy) {
                    if !IsDefined(firstEnemy) {
                        firstEnemy = enemy;
                    }
                    let eAtt: ref<AttitudeAgent> = enemy.GetAttitudeAgent();
                    if IsDefined(sableAtt) && IsDefined(eAtt) {
                        sableAtt.SetAttitudeTowards(eAtt, EAIAttitude.AIA_Hostile);
                        eAtt.SetAttitudeTowards(sableAtt, EAIAttitude.AIA_Hostile);
                        sableAtt.SetAttitudeTowardsAgentGroup(eAtt, sableAtt, EAIAttitude.AIA_Hostile);
                    }
                    TargetTrackingExtension.InjectThreat(npc, enemy);
                    if IsDefined(sableTtc) {
                        sableTtc.AddThreat(enemy, true, enemy.GetWorldPosition(), 1.00, 30.00, true);
                        sableTtc.SetThreatAccuracy(enemy, 1.00);
                        sableTtc.SetThreatBeliefAccuracy(enemy, 1.00);
                        sableTtc.ActivateThreat(enemy);
                    }
                    let eTtc: ref<TargetTrackerComponent> = enemy.GetTargetTrackerComponent();
                    if IsDefined(eTtc) {
                        eTtc.AddThreat(npc, true, npc.GetWorldPosition(), 0.45, 20.00, false);
                    }
                }
            }
        }

        if IsDefined(firstEnemy) {
            let inCombat: Bool = NPCPuppet.IsInCombat(npc);
            if !inCombat {
                NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Combat);
                AIActionHelper.TryStartCombatWithTarget(npc, firstEnemy);
                let reactComp: ref<ReactionManagerComponent> = npc.GetStimReactionComponent();
                if IsDefined(reactComp) {
                    reactComp.TriggerCombat(firstEnemy);
                }
            }
            let weaponInHand: ref<WeaponObject> = ScriptedPuppet.GetWeaponRight(npc);
            if !IsDefined(weaponInHand) && (nowSim - this.m_allyCombatLastDrawAt) >= 2.50 && IsDefined(aiComp) {
                this.m_allyCombatLastDrawAt = nowSim;
                if (nowSim - this.m_allyCombatStartedAt) >= 2.50 {
                    let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
                    let shingenId: ItemID = ItemID.FromTDBID(t"Items.Preset_Shingen_Default");
                    if IsDefined(ts) && ts.GetItemQuantity(npc, shingenId) == 0 {
                        ts.GiveItem(npc, shingenId, 1);
                    }
                    let eqCmd: ref<AIEquipCommand> = new AIEquipCommand();
                    eqCmd.slotId = t"AttachmentSlots.WeaponRight";
                    eqCmd.itemId = t"Items.Preset_Shingen_Default";
                    eqCmd.failIfItemNotFound = false;
                    aiComp.SendCommand(eqCmd);
                } else {
                    let drawCmd: ref<AISwitchToPrimaryWeaponCommand> = new AISwitchToPrimaryWeaponCommand();
                    drawCmd.unEquip = false;
                    aiComp.SendCommand(drawCmd);
                }
            }
        }

        let elapsedCombat: Float = nowSim - this.m_allyCombatStartedAt;
        if !this.m_allyCombatDiagLogged || (!this.m_allyCombatDiag2Logged && elapsedCombat >= 2.00) {
            if !this.m_allyCombatDiagLogged {
                this.m_allyCombatDiagLogged = true;
            } else {
                this.m_allyCombatDiag2Logged = true;
            }
            let inWsDiag: Bool = this.IsObjectInWorkspot(npc);
            let recOk: Bool = Equals(npc.GetRecordID(), t"Character.DeadChannel_SableCombat");
            let hasThreat: Bool = IsDefined(sableTtc) && sableTtc.HasHostileThreat(false, false);
            let attStr: String = "none";
            if IsDefined(sableAtt) && IsDefined(firstEnemy) && IsDefined(firstEnemy.GetAttitudeAgent()) {
                attStr = ToString(sableAtt.GetAttitudeTowards(firstEnemy.GetAttitudeAgent()));
            }
            let sPosD: Vector4 = npc.GetWorldPosition();
            let e1ZStr: String = "na";
            if EntityID.IsDefined(enemy1Id) && des.IsSpawned(enemy1Id) {
                let e1Obj: ref<GameObject> = des.GetEntity(enemy1Id) as GameObject;
                if IsDefined(e1Obj) {
                    let e1Pos: Vector4 = e1Obj.GetWorldPosition();
                    e1ZStr = FloatToStringPrec(e1Pos.Z, 2);
                }
            }
            let e2ZStr: String = "na";
            if EntityID.IsDefined(enemy2Id) && des.IsSpawned(enemy2Id) {
                let e2Obj: ref<GameObject> = des.GetEntity(enemy2Id) as GameObject;
                if IsDefined(e2Obj) {
                    let e2Pos: Vector4 = e2Obj.GetWorldPosition();
                    e2ZStr = FloatToStringPrec(e2Pos.Z, 2);
                }
            }
            FTLog("[DeadChannel][AllyCombat] t=" + FloatToStringPrec(elapsedCombat, 2)
                + " inWs=" + ToString(inWsDiag)
                + " inCombat=" + ToString(NPCPuppet.IsInCombat(npc))
                + " hasWep=" + ToString(IsDefined(ScriptedPuppet.GetWeaponRight(npc)))
                + " recOk=" + ToString(recOk)
                + " hasThreat=" + ToString(hasThreat)
                + " attE1=" + attStr
                + " sZ=" + FloatToStringPrec(sPosD.Z, 2)
                + " e1Z=" + e1ZStr
                + " e2Z=" + e2ZStr);
        }
    }

    public final func DisengageNpcFromCombatAlly(npcId: EntityID, player: ref<PlayerPuppet>) -> Void {
        this.m_allyCombatStartedAt = 0.00;
        this.m_allyCombatLastDrawAt = -10.00;
        this.m_allyCombatDiagLogged = false;
        this.m_allyCombatDiag2Logged = false;
        if !EntityID.IsDefined(npcId) || !IsDefined(player) {
            return;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsSpawned(npcId) {
            return;
        }
        let npc: ref<NPCPuppet> = des.GetEntity(npcId) as NPCPuppet;
        if !IsDefined(npc) || npc.IsDead() {
            return;
        }
        let ttc: ref<TargetTrackerComponent> = npc.GetTargetTrackerComponent();
        if IsDefined(ttc) {
            ttc.ClearThreats();
        }
        let aiComp: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if IsDefined(aiComp) {
            let holsterCmd: ref<AISwitchToPrimaryWeaponCommand> = new AISwitchToPrimaryWeaponCommand();
            holsterCmd.unEquip = true;
            aiComp.SendCommand(holsterCmd);
            let curRole: ref<AIRole> = aiComp.GetAIRole();
            if IsDefined(curRole) && NotEquals(curRole.GetRoleEnum(), EAIRole.None) {
                AIHumanComponent.SetCurrentRole(npc, new AINoRole());
            }
        }
        StatusEffectHelper.RemoveStatusEffect(npc, t"BaseStatusEffect.FollowerDamage");
        this.EnsureNpcImmortal(npc.GetEntityID(), false, n"DeadChannelSableAlly");
        this.MakeNpcPassiveNeutral(npc, player);
    }

    public final func IsNpcNeutralized(id: EntityID, anchorPos: Vector4, combatElapsed: Float) -> Bool {
        if !EntityID.IsDefined(id) {
            return true;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsManaged(id) {
            return true;
        }
        if !des.IsSpawned(id) {
            if des.IsSpawning(id) && (combatElapsed <= 0.01 || combatElapsed < 6.00) {
                return false;
            }
            return combatElapsed > 0.01;
        }
        let npc: ref<NPCPuppet> = des.GetEntity(id) as NPCPuppet;
        if !IsDefined(npc) {
            return true;
        }
        if npc.IsDead()
            || ScriptedPuppet.IsDefeated(npc)
            || ScriptedPuppet.IsUnconscious(npc)
            || !ScriptedPuppet.IsActive(npc) {
            return true;
        }
        if combatElapsed >= 1.50
            && GameInstance.GetStatPoolsSystem(this.GetGameInstance()).GetStatPoolValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatPoolType.Health, true) <= 1.50 {
            return true;
        }
        let np: Vector4 = npc.GetWorldPosition();
        if AbsF(np.Z - anchorPos.Z) > 8.00 || this.ComputeDistanceSq(np, anchorPos) > 3025.00 {
            return true;
        }
        return false;
    }

    private final func ResolveSpeakerEntityTag(speakerTag: CName) -> CName {
        let loc: Int32 = IsDefined(this.m_worldLock) ? this.m_worldLock.GetLocation() : 0;
        if Equals(speakerTag, n"sable") {
            if loc == 11 {
                return n"DeadChannelSableVilla";
            }
            if loc == 10 {
                return n"DeadChannelSableOrbital";
            }
            if loc == 7 || loc == 8 {
                return n"DeadChannelSableSensoraCtrl";
            }
            if loc == 9 {
                return n"DeadChannelSableSensoraVault";
            }
            if loc == 5 || loc == 6 {
                return n"DeadChannelSableClinic";
            }
            return n"DeadChannelSableBar";
        }
        if Equals(speakerTag, n"vasko") {
            return n"DeadChannelVasko";
        }
        if Equals(speakerTag, n"koga") {
            return n"DeadChannelKoga";
        }
        if Equals(speakerTag, n"mercer") {
            if loc == 10 {
                return n"DeadChannelMercerOrbital";
            }
            return n"DeadChannelMercer";
        }
        if Equals(speakerTag, n"elena") {
            return n"DeadChannelElena";
        }
        if Equals(speakerTag, n"clara") {
            return n"DeadChannelClara";
        }
        if Equals(speakerTag, n"mnemos") {
            return n"DeadChannelMnemos";
        }
        if Equals(speakerTag, n"kuro") {
            return n"DeadChannelKuro";
        }
        if Equals(speakerTag, n"goro") {
            return n"DeadChannelGoro";
        }
        if Equals(speakerTag, n"geneva") {
            if loc == 9 {
                return n"DeadChannelGenevaPurge1";
            }
            return n"DeadChannelGenevaOfficer";
        }
        return n"None";
    }

    public final func ResolveSpeakerEntityID(speakerTag: CName, player: ref<PlayerPuppet>) -> EntityID {
        let entityTag: CName = this.ResolveSpeakerEntityTag(speakerTag);
        if IsNameValid(entityTag) && NotEquals(entityTag, n"None") {
            let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
            if IsDefined(des) {
                let taggedId: EntityID = des.GetTaggedID(entityTag);
                if EntityID.IsDefined(taggedId) && des.IsSpawned(taggedId) {
                    return taggedId;
                }
            }
        }
        return player.GetEntityID();
    }

    private final func IsInWorldNpcSpeaker(speakerTag: CName) -> Bool {
        return Equals(speakerTag, n"sable")
            || Equals(speakerTag, n"vasko")
            || Equals(speakerTag, n"koga")
            || Equals(speakerTag, n"mercer")
            || Equals(speakerTag, n"elena")
            || Equals(speakerTag, n"clara")
            || Equals(speakerTag, n"mnemos")
            || Equals(speakerTag, n"kuro")
            || Equals(speakerTag, n"goro")
            || Equals(speakerTag, n"geneva");
    }

    public final func IsActiveLipSyncEntity(id: EntityID) -> Bool {
        return EntityID.IsDefined(id) && EntityID.IsDefined(this.m_lipSyncEntityId) && Equals(id, this.m_lipSyncEntityId) && this.m_lipSyncRemaining > 0.05;
    }

    public final func ClearAmbientLookAts() -> Void {
        this.m_lookAtSableEvt = null;
        this.m_lookAtVaskoEvt = null;
        this.m_lookAtKogaEvt = null;
        this.m_lookAtMercerEvt = null;
        this.m_lookAtElenaEvt = null;
        this.m_lookAtClaraEvt = null;
        this.m_lookAtMnemosEvt = null;
        this.m_ambientMicroShiftAt = 0.00;
        this.m_ambientShiftAltAt = 0.00;
    }

    private final func HasAmbientLookAt(speakerTag: CName) -> Bool {
        if Equals(speakerTag, n"sable") {
            return IsDefined(this.m_lookAtSableEvt);
        }
        if Equals(speakerTag, n"vasko") {
            return IsDefined(this.m_lookAtVaskoEvt);
        }
        if Equals(speakerTag, n"koga") {
            return IsDefined(this.m_lookAtKogaEvt);
        }
        if Equals(speakerTag, n"mercer") {
            return IsDefined(this.m_lookAtMercerEvt);
        }
        if Equals(speakerTag, n"elena") {
            return IsDefined(this.m_lookAtElenaEvt);
        }
        if Equals(speakerTag, n"clara") {
            return IsDefined(this.m_lookAtClaraEvt);
        }
        if Equals(speakerTag, n"mnemos") {
            return IsDefined(this.m_lookAtMnemosEvt);
        }
        return false;
    }

    public final func ApplyNpcRelaxedStandState(npc: ref<NPCPuppet>, opt speakerTag: CName) -> Void {
        if !IsDefined(npc) || npc.IsDead() {
            return;
        }
        NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Relaxed);
        NPCPuppet.ChangeUpperBodyState(npc, gamedataNPCUpperBodyState.Normal);
        NPCPuppet.ChangeStanceState(npc, gamedataNPCStanceState.Stand);
        let npcState: ref<AnimFeature_NPCState> = new AnimFeature_NPCState();
        npcState.state = EnumInt(gamedataNPCHighLevelState.Relaxed);
        AnimationControllerComponent.ApplyFeatureToReplicate(npc, n"NPCState", npcState);
        AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(npc, n"Relaxed", 1.00);
        if Equals(speakerTag, n"vasko") {
            AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(npc, n"LowlifeLocomotion", 1.00);
        } else if Equals(speakerTag, n"sable") || Equals(speakerTag, n"clara") {
            AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(npc, n"NightlifeLocomotion", 1.00);
        } else if Equals(speakerTag, n"koga") {
            AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(npc, n"WorkerLocomotion", 1.00);
        } else if Equals(speakerTag, n"mercer") || Equals(speakerTag, n"elena") || Equals(speakerTag, n"mnemos") {
            AnimationControllerComponent.SetAnimWrapperWeightOnOwnerAndItems(npc, n"PoshLocomotion", 1.00);
        }
    }

    private final func ShouldAmbientMicroShift(speakerTag: CName, nowSim: Float) -> Bool {
        if Equals(speakerTag, n"sable") || Equals(speakerTag, n"mercer") || Equals(speakerTag, n"elena") || Equals(speakerTag, n"mnemos") {
            if nowSim >= this.m_ambientShiftAltAt {
                this.m_ambientShiftAltAt = nowSim + 3.20;
                return true;
            }
            return false;
        }
        if nowSim >= this.m_ambientMicroShiftAt {
            this.m_ambientMicroShiftAt = nowSim + 3.20;
            return true;
        }
        return false;
    }

    public final func RefreshAmbientNpcPresence(id: EntityID, speakerTag: CName, player: ref<PlayerPuppet>) -> Void {
        if !EntityID.IsDefined(id) || !IsDefined(player) || this.IsActiveLipSyncEntity(id) {
            return;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsSpawned(id) {
            return;
        }
        let npc: ref<NPCPuppet> = des.GetEntity(id) as NPCPuppet;
        if !IsDefined(npc) || npc.IsDead() {
            return;
        }
        if this.ComputeDistanceSq(player.GetWorldPosition(), npc.GetWorldPosition()) <= 144.00 {
            let inWorkspot: Bool = this.IsObjectInWorkspot(npc);
            if !this.HasAmbientLookAt(speakerTag) {
                if !inWorkspot {
                    this.ApplyNpcRelaxedStandState(npc, speakerTag);
                }
                let cat: Int32;
                let idle: Int32;
                this.GetNpcMoodParams(speakerTag, cat, idle);
                this.ApplyNpcFacialState(npc, cat, idle, 0);
                this.OrientAndTrackNpcTowardsPlayer(npc, speakerTag, player, false);
            } else {
                let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
                if this.ShouldAmbientMicroShift(speakerTag, nowSim) {
                    this.m_lipSyncGestureIdx += 1;
                    let mIdx: Int32 = this.m_lipSyncGestureIdx % 3;
                    let off: Vector4;
                    if mIdx == 0 {
                        off = new Vector4(0.05, 0.00, -0.03, 0.00);
                    } else if mIdx == 1 {
                        off = new Vector4(-0.05, 0.02, 0.02, 0.00);
                    } else {
                        off = new Vector4(0.00, 0.00, 0.00, 0.00);
                    }
                    this.ApplyNpcConversationalLookAt(npc, speakerTag, player, off);
                }
            }
        }
    }

    public final func ApplyNpcConversationalLookAt(npc: ref<NPCPuppet>, speakerTag: CName, player: ref<PlayerPuppet>, opt targetOffset: Vector4) -> Void {
        if !IsDefined(npc) || !IsDefined(player) || npc.IsDead() {
            return;
        }
        if Equals(speakerTag, n"sable") && IsDefined(this.m_lookAtSableEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtSableEvt);
            this.m_lookAtSableEvt = null;
        } else if Equals(speakerTag, n"vasko") && IsDefined(this.m_lookAtVaskoEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtVaskoEvt);
            this.m_lookAtVaskoEvt = null;
        } else if Equals(speakerTag, n"koga") && IsDefined(this.m_lookAtKogaEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtKogaEvt);
            this.m_lookAtKogaEvt = null;
        } else if Equals(speakerTag, n"mercer") && IsDefined(this.m_lookAtMercerEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtMercerEvt);
            this.m_lookAtMercerEvt = null;
        } else if Equals(speakerTag, n"elena") && IsDefined(this.m_lookAtElenaEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtElenaEvt);
            this.m_lookAtElenaEvt = null;
        } else if Equals(speakerTag, n"clara") && IsDefined(this.m_lookAtClaraEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtClaraEvt);
            this.m_lookAtClaraEvt = null;
        } else if Equals(speakerTag, n"mnemos") && IsDefined(this.m_lookAtMnemosEvt) {
            LookAtRemoveEvent.QueueRemoveLookatEvent(npc, this.m_lookAtMnemosEvt);
            this.m_lookAtMnemosEvt = null;
        }

        let lookAtEvent: ref<LookAtAddEvent> = new LookAtAddEvent();
        lookAtEvent.SetEntityTarget(player, n"pla_default_tgt", targetOffset);
        lookAtEvent.SetStyle(animLookAtStyle.Normal);
        lookAtEvent.request.limits.softLimitDegrees = 360.00;
        lookAtEvent.request.limits.hardLimitDegrees = 270.00;
        lookAtEvent.request.limits.backLimitDegrees = 210.00;
        lookAtEvent.request.limits.hardLimitDistance = GetLookAtLimitDistanceValue(animLookAtLimitDistanceType.None);
        lookAtEvent.request.calculatePositionInParentSpace = true;
        lookAtEvent.bodyPart = n"Eyes";

        let parts: array<LookAtPartRequest>;
        let headReq: LookAtPartRequest;
        headReq.partName = n"Head";
        headReq.weight = 0.82;
        headReq.suppress = 0.80;
        headReq.mode = 0;
        ArrayPush(parts, headReq);

        let chestReq: LookAtPartRequest;
        chestReq.partName = n"Chest";
        chestReq.weight = 0.42;
        chestReq.suppress = 0.65;
        chestReq.mode = 0;
        ArrayPush(parts, chestReq);

        lookAtEvent.SetAdditionalPartsArray(parts);
        npc.QueueEvent(lookAtEvent);

        if Equals(speakerTag, n"sable") {
            this.m_lookAtSableEvt = lookAtEvent;
        } else if Equals(speakerTag, n"vasko") {
            this.m_lookAtVaskoEvt = lookAtEvent;
        } else if Equals(speakerTag, n"koga") {
            this.m_lookAtKogaEvt = lookAtEvent;
        } else if Equals(speakerTag, n"mercer") {
            this.m_lookAtMercerEvt = lookAtEvent;
        } else if Equals(speakerTag, n"elena") {
            this.m_lookAtElenaEvt = lookAtEvent;
        } else if Equals(speakerTag, n"clara") {
            this.m_lookAtClaraEvt = lookAtEvent;
        } else if Equals(speakerTag, n"mnemos") {
            this.m_lookAtMnemosEvt = lookAtEvent;
        }
    }

    public final func OrientAndTrackNpcTowardsPlayer(npc: ref<NPCPuppet>, speakerTag: CName, player: ref<PlayerPuppet>, snapIfTurnedAway: Bool) -> Void {
        if !IsDefined(npc) || !IsDefined(player) || npc.IsDead() {
            return;
        }
        if !this.IsObjectInWorkspot(npc) {
            let nPos: Vector4 = npc.GetWorldPosition();
            let pPos: Vector4 = player.GetWorldPosition();
            let dx: Float = pPos.X - nPos.X;
            let dy: Float = pPos.Y - nPos.Y;
            let dist2D: Float = SqrtF(dx * dx + dy * dy);
            if dist2D > 0.20 {
                if snapIfTurnedAway {
                    let fwd: Vector4 = npc.GetWorldForward();
                    let dot: Float = (fwd.X * dx + fwd.Y * dy) / dist2D;
                    if dot < 0.45 {
                        let dir: Vector4 = new Vector4(dx, dy, 0.00, 0.00);
                        let ang: EulerAngles = Vector4.ToRotation(dir);
                        ang.Pitch = 0.00;
                        ang.Roll = 0.00;
                        GameInstance.GetTeleportationFacility(this.GetGameInstance()).Teleport(npc, nPos, ang);
                    }
                }
                let ai: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                if IsDefined(ai) {
                    let rotCmd: ref<AIRotateToCommand> = new AIRotateToCommand();
                    rotCmd.target.entity = player;
                    rotCmd.angleTolerance = 6.00;
                    rotCmd.angleOffset = 0.00;
                    rotCmd.speed = 180.00;
                    ai.SendCommand(rotCmd);
                }
            }
        }
        this.ApplyNpcConversationalLookAt(npc, speakerTag, player);
    }

    private final func ApplyNpcFacialState(npc: ref<NPCPuppet>, category: Int32, idle: Int32, opt photoPose: Int32) -> Void {
        if !IsDefined(npc) || npc.IsDead() {
            return;
        }
        let react: ref<AnimFeature_FacialReaction> = new AnimFeature_FacialReaction();
        react.category = category;
        react.idle = idle;
        AnimationControllerComponent.ApplyFeatureToReplicate(npc, n"FacialReaction", react);

        let pm: ref<AnimFeature_PhotomodeFacial> = new AnimFeature_PhotomodeFacial();
        pm.facialPoseIndex = photoPose;
        AnimationControllerComponent.ApplyFeatureToReplicate(npc, n"PhotomodeFacial", pm);
    }

    private final func GetNpcMoodParams(speakerTag: CName, out category: Int32, out idle: Int32) -> Void {
        if Equals(speakerTag, n"vasko") {
            category = 1;
            idle = 3;
            return;
        }
        category = 3;
        idle = 1;
    }

    public final func StopNpcLipSync() -> Void {
        this.m_lipSyncToken += 1;
        this.m_lipSyncRemaining = 0.00;
        if EntityID.IsDefined(this.m_lipSyncEntityId) {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_lipSyncEntityId) as NPCPuppet;
            if IsDefined(npc) && !npc.IsDead() {
                let cat: Int32;
                let idle: Int32;
                this.GetNpcMoodParams(this.m_lipSyncSpeakerTag, cat, idle);
                this.ApplyNpcFacialState(npc, cat, idle, 0);
            }
        }
        this.m_lipSyncEntityId = new EntityID();
    }

    private final func StartNpcLipSync(speakerTag: CName, entityId: EntityID, duration: Float) -> Void {
        this.StopNpcLipSync();
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !this.IsInWorldNpcSpeaker(speakerTag) || !EntityID.IsDefined(entityId) || !IsDefined(player) || Equals(entityId, player.GetEntityID()) || duration <= 0.15 {
            return;
        }
        let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, entityId) as NPCPuppet;
        if !IsDefined(npc) || npc.IsDead() {
            return;
        }
        if NotEquals(speakerTag, n"goro") {
            if !this.IsObjectInWorkspot(npc) {
                this.ApplyNpcRelaxedStandState(npc, speakerTag);
            }
            this.OrientAndTrackNpcTowardsPlayer(npc, speakerTag, player, true);
        }

        this.m_lipSyncToken += 1;
        this.m_lipSyncEntityId = entityId;
        this.m_lipSyncSpeakerTag = speakerTag;
        this.m_lipSyncStepIdx = 0;
        this.m_lipSyncGestureIdx = 0;
        this.m_lipSyncRemaining = duration;

        let cb: ref<DeadChannelLipSyncCallback> = new DeadChannelLipSyncCallback();
        cb.system = this;
        cb.token = this.m_lipSyncToken;
        GameInstance.GetDelaySystem(game).DelayCallback(cb, 0.04, false);
    }

    public final func OnLipSyncTick(token: Int32) -> Void {
        if token != this.m_lipSyncToken || this.m_pausedByUiMenu {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, this.m_lipSyncEntityId) as NPCPuppet;
        let cat: Int32;
        let idle: Int32;
        let photoPose: Int32 = 0;

        this.m_lipSyncRemaining -= 0.11;
        if !IsDefined(npc) || npc.IsDead() || this.m_lipSyncRemaining <= 0.08 {
            if IsDefined(npc) && !npc.IsDead() {
                this.GetNpcMoodParams(this.m_lipSyncSpeakerTag, cat, idle);
                this.ApplyNpcFacialState(npc, cat, idle, 0);
                if NotEquals(this.m_lipSyncSpeakerTag, n"goro") {
                    let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
                    if IsDefined(player) {
                        this.ApplyNpcConversationalLookAt(npc, this.m_lipSyncSpeakerTag, player);
                    }
                }
            }
            this.m_lipSyncEntityId = new EntityID();
            return;
        }

        let slot: Int32 = this.m_lipSyncStepIdx % 10;
        this.m_lipSyncStepIdx += 1;
        switch slot {
            case 0:
                cat = 3;
                idle = 8;
                photoPose = 11;
                break;
            case 1:
                cat = 0;
                idle = 0;
                photoPose = 0;
                break;
            case 2:
                cat = 3;
                idle = 11;
                photoPose = 12;
                break;
            case 3:
                cat = 3;
                idle = 5;
                photoPose = 14;
                break;
            case 4:
                cat = 1;
                idle = 3;
                photoPose = 0;
                break;
            case 5:
                cat = 3;
                idle = 9;
                photoPose = 13;
                break;
            case 6:
                cat = 3;
                idle = 10;
                photoPose = 8;
                break;
            case 7:
                cat = 0;
                idle = 0;
                photoPose = 0;
                break;
            case 8:
                cat = 3;
                idle = 1;
                photoPose = 11;
                break;
            default:
                cat = 2;
                idle = 2;
                photoPose = 0;
                break;
        }
        this.ApplyNpcFacialState(npc, cat, idle, photoPose);

        if NotEquals(this.m_lipSyncSpeakerTag, n"goro") && (this.m_lipSyncStepIdx % 4) == 0 {
            let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
            if IsDefined(player) {
                let g: Int32 = this.m_lipSyncGestureIdx % 4;
                this.m_lipSyncGestureIdx += 1;
                let off: Vector4;
                if g == 0 {
                    off = new Vector4(0.08, 0.00, -0.06, 0.00);
                } else if g == 1 {
                    off = new Vector4(-0.08, 0.02, 0.04, 0.00);
                } else if g == 2 {
                    off = new Vector4(0.03, -0.02, -0.07, 0.00);
                } else {
                    off = new Vector4(-0.04, 0.02, 0.05, 0.00);
                }
                this.ApplyNpcConversationalLookAt(npc, this.m_lipSyncSpeakerTag, player, off);
                if !this.IsObjectInWorkspot(npc) {
                    let ai: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                    if IsDefined(ai) {
                        let rotCmd: ref<AIRotateToCommand> = new AIRotateToCommand();
                        rotCmd.target.entity = player;
                        rotCmd.angleTolerance = 5.00;
                        rotCmd.angleOffset = g == 1 ? 8.00 : (g == 2 ? -8.00 : 0.00);
                        rotCmd.speed = 110.00;
                        ai.SendCommand(rotCmd);
                    }
                }
            }
        }

        let cb: ref<DeadChannelLipSyncCallback> = new DeadChannelLipSyncCallback();
        cb.system = this;
        cb.token = token;
        GameInstance.GetDelaySystem(game).DelayCallback(cb, 0.11, false);
    }

    public final func EnsureAlleyShellSpawned() -> EntityID {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if !this.IsStaticPropAliveOrSpawning(this.m_alleyShellId) {
                ses.DespawnTagged(n"DeadChannelAlleyShell");
                this.m_alleyShellId = this.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_alley_collider_shell.ent",
                    new Vector4(-1120.00, 1761.00, 680.00, 1.00),
                    0.00,
                    n"DeadChannelAlleyShell"
                );
            }
        }
        return this.m_alleyShellId;
    }

    public final func EnsureGridShellSpawned() -> EntityID {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() && !this.IsStaticPropAliveOrSpawning(this.m_gridShellId) {
            ses.DespawnTagged(n"DeadChannelGridShell");
            this.m_gridShellId = this.SpawnStaticProp(
                r"dead_channel\\entities\\dc_grid_collider_shell.ent",
                new Vector4(-1120.00, 1930.00, -320.00, 1.00),
                0.00,
                n"DeadChannelGridShell"
            );
        }
        return this.m_gridShellId;
    }

    public final func EnsureDeepGridShellSpawned() -> EntityID {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() && !this.IsStaticPropAliveOrSpawning(this.m_deepGridShellId) {
            ses.DespawnTagged(n"DeadChannelDeepGridShell");
            this.m_deepGridShellId = this.SpawnStaticProp(
                r"dead_channel\\entities\\dc_deep_grid_shell.ent",
                new Vector4(-1120.00, 2060.00, -480.00, 1.00),
                0.00,
                n"DeadChannelDeepGridShell"
            );
        }
        return this.m_deepGridShellId;
    }

    public final func CleanupAllIsolatedShells() -> Void {
        this.ClearAmbientLookAts();
        this.m_labForceBar = false;
        this.m_labForceClinic = false;
        this.m_lastVanillaBarSweepAt = -10.00;
        this.m_lastBarCommCheckAt = -999.00;
        this.m_lastClinicCommCheckAt = -999.00;
        this.StandPlayerUpFromSurgicalChair();
        if IsDefined(this.m_payphones) {
            this.m_payphones.Cleanup();
        }
        if IsDefined(this.m_hardwire) {
            this.m_hardwire.CleanupGreyDockProps();
            this.m_hardwire.CleanupGridProps();
        }
        if IsDefined(this.m_act01) {
            this.m_act01.CleanupEntities();
        }
        if IsDefined(this.m_act02) {
            this.m_act02.CleanupEntities();
        }
        if IsDefined(this.m_act03) {
            this.m_act03.CleanupEntities();
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
        }
        this.m_labForceSimStim = false;
        this.HideSimStimHud();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            des.DeleteTagged(n"DeadChannelWorkspot");
            des.DeleteTagged(n"DeadChannelPlayerChairWS");
        }
        this.m_playerChairAnchorId = new EntityID();
        this.ResetWorkspotTracking();
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelAlleyShell");
            ses.DespawnTagged(n"DeadChannelWestBarShell");
            ses.DespawnTagged(n"DeadChannelEastClinicShell");
            ses.DespawnTagged(n"DeadChannelGridShell");
            ses.DespawnTagged(n"DeadChannelDeepGridShell");
        }
        this.m_alleyShellId = new EntityID();
        this.m_gridShellId = new EntityID();
        this.m_deepGridShellId = new EntityID();
    }

    private final func DispatchPostTeleportAction(postActionId: Int32) -> Void {
        if postActionId >= 500 && IsDefined(this.m_act04) {
            this.m_act04.OnPostTeleport(postActionId);
        } else if postActionId >= 400 && IsDefined(this.m_act03) {
            this.m_act03.OnPostTeleport(postActionId);
        } else if postActionId >= 300 && IsDefined(this.m_act02) {
            this.m_act02.OnPostTeleport(postActionId);
        } else if postActionId >= 200 && IsDefined(this.m_act01) {
            this.m_act01.OnPostTeleport(postActionId);
        } else if IsDefined(this.m_act00) {
            this.m_act00.OnPostTeleport(postActionId);
        }
    }

    public final func PrewarmAndTeleport(destPos: Vector4, destYaw: Float, destLocation: Int32, postActionId: Int32) -> Void {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            return;
        }
        this.m_teleportToken += 1;
        let token: Int32 = this.m_teleportToken;

        this.StandPlayerUpFromSurgicalChair();
        this.HideWorldInteraction();
        this.HideDialogChoices();
        this.ClearAmbientLookAts();
        this.ClearMappin();

        if destLocation == 0 {
            if IsDefined(this.m_worldLock) {
                this.m_worldLock.SetOffGridState(player, false, 0);
            }
            let groundZ: Float = this.FindGroundZ(destPos);
            let finalNcPos: Vector4 = new Vector4(destPos.X, destPos.Y, groundZ + 0.15, 1.00);
            let ang: EulerAngles;
            ang.Yaw = destYaw;
            GameInstance.GetTeleportationFacility(game).Teleport(player, finalNcPos, ang);
            this.DispatchPostTeleportAction(postActionId);
            return;
        }

        if destLocation >= 3 && destLocation != 12 {
            if destLocation >= 7 && destLocation <= 9 {
                this.SetMikoshiVaultVariantActive(true);
            } else if destLocation == 10 {
                this.SetOrbitalStationActive(true);
            } else if destLocation == 11 {
                this.SetVillaMarfilLightingActive(true);
            }
            if IsDefined(this.m_worldLock) {
                this.m_worldLock.SetOffGridState(player, true, destLocation);
            }
            let safeZ: Float = destPos.Z;
            if destLocation == 13 {
                let g13: Float = this.FindFloorZInRange(destPos, 1.50, 8.00, 4.00);
                safeZ = MaxF(0.65, g13) + 0.16;
            } else {
                let groundZ: Float = (destLocation == 9 || destLocation == 10 || destLocation == 11)
                    ? this.FindFloorZInRange(destPos, destPos.Z, 1.50, 2.00)
                    : (destLocation >= 7 ? this.FindFloorZNear(destPos, destPos.Z) : this.FindGroundZ(destPos));
                safeZ = AbsF(groundZ - destPos.Z) <= 1.80 ? groundZ + 0.14 : destPos.Z;
            }
            let finalRealPos: Vector4 = new Vector4(destPos.X, destPos.Y, safeZ, 1.00);
            let ang3: EulerAngles;
            ang3.Yaw = destYaw;
            GameInstance.GetTeleportationFacility(game).Teleport(player, finalRealPos, ang3);
            this.DispatchPostTeleportAction(postActionId);
            return;
        }

        if destLocation == 1 {
            this.EnsureAlleyShellSpawned();
            if IsDefined(this.m_hardwire) {
                this.m_hardwire.EnsureGreyDockPropsSpawned();
            }
            if IsDefined(this.m_payphones) {
                this.m_payphones.EnsureBoothsSpawned();
            }
        } else if destLocation == 2 {
            this.EnsureGridShellSpawned();
            if IsDefined(this.m_hardwire) {
                this.m_hardwire.EnsureGridPropsSpawned();
            }
        } else if destLocation == 12 {
            this.EnsureDeepGridShellSpawned();
        }

        this.ProcessTeleportPrewarm(token, destPos, destYaw, destLocation, postActionId, 0);
    }

    public final func ProcessTeleportPrewarm(
        token: Int32,
        destPos: Vector4,
        destYaw: Float,
        destLocation: Int32,
        postActionId: Int32,
        attempt: Int32
    ) -> Void {
        if token != this.m_teleportToken {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(player) {
            return;
        }

        let shellReady: Bool = false;
        if IsDefined(ses) {
            if destLocation == 2 {
                shellReady = EntityID.IsDefined(this.m_gridShellId) && ses.IsSpawned(this.m_gridShellId);
            } else if destLocation == 12 {
                shellReady = EntityID.IsDefined(this.m_deepGridShellId) && ses.IsSpawned(this.m_deepGridShellId);
            } else {
                shellReady = EntityID.IsDefined(this.m_alleyShellId) && ses.IsSpawned(this.m_alleyShellId);
            }
        }
        if shellReady || attempt >= 15 {
            if IsDefined(this.m_worldLock) {
                this.m_worldLock.SetOffGridState(player, true, destLocation);
            }
            let ang: EulerAngles;
            ang.Yaw = destYaw;
            GameInstance.GetTeleportationFacility(game).Teleport(player, destPos, ang);
            this.DispatchPostTeleportAction(postActionId);
            return;
        }

        let cb: ref<DeadChannelTeleportPrewarmCallback> = new DeadChannelTeleportPrewarmCallback();
        cb.system = this;
        cb.token = token;
        cb.destPos = destPos;
        cb.destYaw = destYaw;
        cb.destLocation = destLocation;
        cb.postActionId = postActionId;
        cb.attempt = attempt + 1;
        GameInstance.GetDelaySystem(game).DelayCallback(cb, 0.10, false);
    }

    // --- Guardas de Prólogo, Menús y Audio ---

    public final func OnPlayerSpawnGraceEnded() -> Void {
        this.m_spawnGraceEnded = true;
    }

    public final func IsDialogActive() -> Bool {
        return this.m_dialogActive;
    }

    public final func IsOurDialogHubIdPublic(id: Int32) -> Bool {
        return this.IsOurDialogHubId(id);
    }

    public final func IsDialogActiveForOwner(ownerTag: CName) -> Bool {
        return this.m_dialogActive && Equals(this.m_dialogOwnerTag, ownerTag);
    }

    public final func IsInteractionActive() -> Bool {
        return this.m_interactionShown;
    }

    public final func IsInteractionGuardActive() -> Bool {
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        return nowSim < this.m_interactionGuardUntil;
    }

    public final func IsInSystemOrPauseMenu() -> Bool {
        let sysHandler: wref<inkISystemRequestsHandler> = GameInstance.GetSystemRequestsHandler();
        if IsDefined(sysHandler) && (sysHandler.IsPreGame() || sysHandler.IsGamePaused()) {
            return true;
        }
        let uiSystemBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UI_System);
        if IsDefined(uiSystemBB) && uiSystemBB.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu) {
            return true;
        }
        return false;
    }

    public final func IsPhoneOverlayOpen() -> Bool {
        let comBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UI_ComDevice);
        if !IsDefined(comBB) {
            return false;
        }
        let comDef: ref<UI_ComDeviceDef> = GetAllBlackboardDefs().UI_ComDevice;
        return comBB.GetBool(comDef.isDisplayingMessage)
            || comBB.GetBool(comDef.ContactsActive)
            || comBB.GetBool(comDef.SmsMessengerActive);
    }

    public final func IsControllingDevice() -> Bool {
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            return false;
        }
        let tcs: ref<TakeOverControlSystem> = player.GetTakeOverControlSystem();
        return IsDefined(tcs) && tcs.IsDeviceControlled();
    }

    public final func IsUiBlockingWorldInput() -> Bool {
        return this.m_isCrtPopupOpen || this.IsInSystemOrPauseMenu() || this.IsPhoneOverlayOpen() || this.IsControllingDevice();
    }

    public final func IsNativeInteractionHubBlocking() -> Bool {
        if this.IsOffGridActive() {
            return false;
        }
        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
        if !IsDefined(uiBB) {
            return false;
        }
        let hubDef: ref<UIInteractionsDef> = GetAllBlackboardDefs().UIInteractions;
        let inter: InteractionChoiceHubData = FromVariant<InteractionChoiceHubData>(uiBB.GetVariant(hubDef.InteractionChoiceHub));
        return inter.active && !this.IsOurInteractionHubId(inter.id);
    }

    public final func IsSessionActive(player: ref<PlayerPuppet>) -> Bool {
        return IsDefined(player)
            && !player.IsReplacer()
            && DeadChannelSessionService.IsSessionReady();
    }

    public final func IsGameplayReady(player: ref<PlayerPuppet>) -> Bool {
        return IsDefined(player)
            && !player.IsReplacer()
            && DeadChannelSessionService.IsSessionReady()
            && !this.IsInSystemOrPauseMenu();
    }

    public final func IsInFullGameplayTier(player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) || !this.m_spawnGraceEnded {
            return false;
        }
        let psmBB: ref<IBlackboard> = player.GetPlayerStateMachineBlackboard();
        if !IsDefined(psmBB) {
            return false;
        }
        let tier: Int32 = psmBB.GetInt(GetAllBlackboardDefs().PlayerStateMachine.SceneTier);
        if this.IsOffGridActive() {
            return tier >= EnumInt(GameplayTier.Tier1_FullGameplay) && tier <= EnumInt(GameplayTier.Tier3_LimitedGameplay);
        }
        return tier == EnumInt(GameplayTier.Tier1_FullGameplay);
    }

    public final func HasReachedNightCityAct1(player: ref<PlayerPuppet>) -> Bool {
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if !IsDefined(jm) {
            return false;
        }
        let qDex: wref<JournalEntry> = jm.GetEntryByString("quests/main_quest/prologue/q001_02_dex", "gameJournalQuest");
        if IsDefined(qDex) {
            let stDex: gameJournalEntryState = jm.GetEntryState(qDex);
            if Equals(stDex, gameJournalEntryState.Active) || Equals(stDex, gameJournalEntryState.Succeeded) {
                return true;
            }
        }
        let ripPhase: wref<JournalEntry> = jm.GetEntryByString("quests/main_quest/prologue/q001_01_victor/ripperdoc", "gameJournalQuestPhase");
        if IsDefined(ripPhase) && Equals(jm.GetEntryState(ripPhase), gameJournalEntryState.Active) && IsDefined(player) {
            let chairPos: Vector4 = new Vector4(-1546.58, 1234.84, 12.21, 1.00);
            if this.ComputeDistanceSq(player.GetWorldPosition(), chairPos) <= 16.00 {
                return false;
            }
        }
        let qVic: wref<JournalEntry> = jm.GetEntryByString("quests/main_quest/prologue/q001_01_victor", "gameJournalQuest");
        if IsDefined(qVic) {
            let stVic: gameJournalEntryState = jm.GetEntryState(qVic);
            if Equals(stVic, gameJournalEntryState.Active) || Equals(stVic, gameJournalEntryState.Succeeded) {
                return true;
            }
        }
        let qAct1: wref<JournalEntry> = jm.GetEntryByString("quests/main_quest/act_01/q101_resurrection", "gameJournalQuest");
        if IsDefined(qAct1) {
            let stAct1: gameJournalEntryState = jm.GetEntryState(qAct1);
            if Equals(stAct1, gameJournalEntryState.Active) || Equals(stAct1, gameJournalEntryState.Succeeded) {
                return true;
            }
        }
        return false;
    }

    public final func ShowRelicBanner(key: CName, fallback: String) -> Void {
        let screenMsg: SimpleScreenMessage;
        screenMsg.isShown = true;
        screenMsg.duration = 5.50;
        screenMsg.message = this.GetLoc(key, fallback);
        screenMsg.isInstant = false;
        screenMsg.type = SimpleMessageType.Relic;
        GameInstance.GetBlackboardSystem(this.GetGameInstance())
            .Get(GetAllBlackboardDefs().UI_Notifications)
            .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(screenMsg), true);
    }

    public final func SyncAudiowareEngineState(fullSync: Bool) -> Void {
        let game: GameInstance = this.GetGameInstance();
        let locSys: ref<LocalizationSystem> = LocalizationSystem.GetInstance(game);
        if fullSync && IsDefined(locSys) {
            locSys.QueueRequest(UpdateLocaleRequest.Create(n"VoiceOver"));
            locSys.QueueRequest(UpdateLocaleRequest.Create(n"Subtitles"));
            locSys.QueueRequest(UpdateGenderRequest.Create());
        }
        DeadChannelAudioBridge.SyncBackendState(game, fullSync);
    }

    public final func PlaySfx(sfxEvent: CName) -> Void {
        let game: GameInstance = this.GetGameInstance();
        this.SyncAudiowareEngineState(false);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        DeadChannelAudioBridge.PlaySfx(game, sfxEvent, player);
    }

    // --- Subtítulos Paginados, Secuencia de Voz y Salto Seguro ---

    private final func ClearCurrentSpeechTracking() -> Void {
        this.m_currentPlayingEvent = n"None";
        this.m_currentPlayingEntity = new EntityID();
        this.m_currentPlayingSpeaker = n"None";
        this.m_currentPlayingBackend = 0;
        this.m_currentPlayingVariant = n"None";
    }

    public final func TrimSubtitleEdges(raw: String) -> String {
        let res: String = raw;
        let len: Int32 = UTF8StrLen(res);
        while len > 0 && Equals(UTF8StrLeft(res, 1), " ") {
            res = UTF8StrRight(res, len - 1);
            len = UTF8StrLen(res);
        }
        while len > 0 && Equals(UTF8StrRight(res, 1), " ") {
            res = UTF8StrLeft(res, len - 1);
            len = UTF8StrLen(res);
        }
        return res;
    }

    public final func PaginateSubtitleText(fullText: String, maxCharsPerPage: Int32) -> array<String> {
        let pages: array<String>;
        let rem: String = this.TrimSubtitleEdges(fullText);
        if Equals(rem, "") {
            return pages;
        }
        let cap: Int32 = Max(60, maxCharsPerPage);
        while UTF8StrLen(rem) > cap {
            let remLen: Int32 = UTF8StrLen(rem);
            let idealSplit: Int32 = remLen <= cap * 2 ? (remLen / 2) : (cap - 15);
            let searchStart: Int32 = Max(30, idealSplit - 48);
            let searchEnd: Int32 = Min(cap, remLen - 20);
            if searchEnd < searchStart {
                searchStart = Max(20, cap - 60);
                searchEnd = Min(cap, remLen - 10);
            }
            let bestSplit: Int32 = -1;
            let bestDist: Int32 = 9999;
            let i: Int32 = searchStart;
            while i <= searchEnd && i < remLen {
                let ch: String = UTF8StrMid(rem, i, 1);
                let nxt: String = (i + 1) < remLen ? UTF8StrMid(rem, i + 1, 1) : "";
                if (Equals(ch, ".") || Equals(ch, "!") || Equals(ch, "?") || Equals(ch, "…")) && Equals(nxt, " ") {
                    let cand: Int32 = i + 1;
                    if cand <= cap {
                        let dist: Int32 = Abs(cand - idealSplit);
                        if dist < bestDist {
                            bestDist = dist;
                            bestSplit = cand;
                        }
                    }
                }
                i += 1;
            }
            if bestSplit < 0 {
                i = searchStart;
                while i <= searchEnd && i < remLen {
                    if Equals(UTF8StrMid(rem, i, 1), " ") {
                        let dist: Int32 = Abs(i - idealSplit);
                        if dist < bestDist {
                            bestDist = dist;
                            bestSplit = i;
                        }
                    }
                    i += 1;
                }
            }
            if bestSplit <= 0 || bestSplit >= remLen {
                bestSplit = cap;
            }
            let head: String = this.TrimSubtitleEdges(UTF8StrLeft(rem, bestSplit));
            let tail: String = this.TrimSubtitleEdges(UTF8StrRight(rem, remLen - bestSplit));
            if NotEquals(head, "") {
                ArrayPush(pages, head);
            }
            if Equals(tail, "") {
                rem = "";
                break;
            }
            rem = tail;
        }
        if NotEquals(rem, "") {
            ArrayPush(pages, rem);
        }
        return pages;
    }

    private final func ResolveBuiltInSubtitle(eventName: CName, preferSpanish: Bool) -> String {
        if preferSpanish {
            switch eventName {
                case n"dc_p0_zero_wake":
                    return "Cielo del color de un televisor en canal muerto... Ni holoteléfono, ni red por aire. Si alguien me busca en Dársena Gris, tendrá que usar cable.";
                case n"dc_p0_rime_phone_01":
                    return "Por fin descuelgas, Cero. Deja de mirar tus ópticas: aquí no hay portadora inalámbrica. Camina hacia el neón del Hotel Cápsula Ataúd 44 al fondo del callejón.";
                case n"dc_p0_zero_ask_who":
                    return "¿Cómo demonios haces sonar cabinas públicas de monedas una detrás de otra por todo el callejón?";
                case n"dc_p0_rime_ans_who":
                    return "Controlo las centralitas locales por línea fija, no el aire. Mientras sigas entre estos muros húmedos, siempre habrá un auricular sonando diez metros por delante de ti.";
                case n"dc_p0_zero_ask_toxin":
                    return "Todavía siento las sinapsis quemadas... ¿Aguantará mi cabeza una proyección física por cable en la Rejilla?";
                case n"dc_p0_rime_ans_toxin":
                    return "Por aire te freirías en tres segundos. Por cable de puerto mural y con el cartucho Kuang-0 regulando el pulso, la sala de prueba cero aguantará el enlace el tiempo justo.";
                case n"dc_p0_zero_accept_pod":
                    return "Entendido. Entro al Ataúd 44, recojo el pase térmico y conecto esa consola por cable.";
                case n"dc_p0_rime_phone_outro":
                    return "Recoge el recibo del monitor CRT e inserta el cartucho ROM en la toma física. Nos vemos dentro de la Rejilla... Cero.";
                case n"dc_p0_grid_intro":
                    return "Enlace cableado estable. Bienvenido a la Rejilla, lejos del ruido de 2077. Recorre la pasarela monocroma y calibra el Nodo de Hielo del fondo.";
                case n"dc_p0_grid_complete":
                    return "Pulso Kuang-0 verificado sin pérdida sináptica. Corto el enlace ahora: regresa a la terminal de anclaje en Dársena Gris cuando quieras volver a Kabuki.";
                case n"dc_a1_rime_phone_01":
                    return "Las líneas de cobre vuelven a cantar, Cero. Alguien en Dársena Gris espera tu nombre. Cruza el arco oeste al Bar El Faro Roto y habla con Vasko tras la barra.";
                case n"dc_a1_zero_ask_bar":
                    return "¿Por qué me mandas a una taberna en lugar de explicármelo directamente por el auricular?";
                case n"dc_a1_rime_ans_bar":
                    return "El cobre lleva voz, no bisturíes ni llaves mecánicas. Quien puede pagar la reconstrucción de tus sinapsis no espera junto a las cabinas públicas.";
                case n"dc_a1_zero_accept_bar":
                    return "Entendido. Cruzo el arco oeste hacia «El Faro Roto».";
                case n"dc_a1_rime_bar_outro":
                    return "Pregunta por la mujer de ópticas selladas en el reservado norte. Y no menciones a Ginebra junto a la puerta.";
                case n"dc_a1_vasko_greet":
                    return "Ojos quemados y paso de callejón largo... Escarcha llamó a mi fijo de pared hace diez minutos. Tu contacto de lentes plateadas espera en el reservado norte.";
                case n"dc_a1_zero_ask_vasko":
                    return "¿De quién es la escolta armada apostada en el callejón trasero, Vasko?";
                case n"dc_a1_vasko_warn":
                    return "Perros de carga con fierros viejos. Cortan el paso hacia la clínica del doctor Koga. Pídele a Sable la llave de la caja eléctrica antes de asomar la cabeza.";
                case n"dc_a1_sable_bar_01":
                    return "Siéntate despacio, Cero. Ópticas selladas al hueso, cero señal por aire y cero paciencia para fantasmas. Mercer dice que sabías perforar cerraduras antes de quedar frito.";
                case n"dc_a1_zero_ask_sable":
                    return "Ópticas selladas, cero red inalámbrica... ¿Cuánto tiempo llevas trabajando con el Coronel Mercer?";
                case n"dc_a1_sable_ans_eyes":
                    return "Lo justo para aprender a no hacer preguntas gratis sobre mis ojos ni sobre Ginebra. Haz tu parte en la toma mural y yo mantendré el plomo lejos de tu nuca.";
                case n"dc_a1_zero_accept_alley":
                    return "Dame esa llave de cobre. Despejaré el callejón trasero y nos vemos en la clínica de Koga.";
                case n"dc_a1_sable_bar_outro":
                    return "Toma la llave del relé. Nada más cruzar el arco este al patio verás la caja de cobre antes de que disparen Goro y Mako: sobrecárgala o acaba con ellos desde cobertura.";
                case n"dc_a1_goro_bark":
                    return "¡Quietos ahí, rata de consola! ¡Nadie cruza el patio trasero hacia la clínica sin permiso!";
                case n"dc_a1_sable_alley_clear":
                    return "Limpio en el patio, Cero. Entra por la puerta norte de hormigón al quirófano de Koga; ya aseguré el fondo con Mercer.";
                case n"dc_a1_koga_intro":
                    return "Tumbado sobre el acero, Cero. Sin anestesia digital ni enlace a la red. Puentearemos tus terminales quemadas con fibra criogénica directa.";
                case n"dc_a1_zero_wince":
                    return "Hágalo rápido, doctor. Siento el cráneo ardiendo cada vez que toco un puerto.";
                case n"dc_a1_koga_post_op":
                    return "Vías estables... pero oye esto en voz baja: esas lesiones no son solo veneno de muelle. Alguien resecó exactamente cuatro horas de memoria sobre Clara. Habla con Mercer.";
                case n"dc_a1_mercer_offer":
                    return "Pulso firme al fin, muchacho. Mi fideicomiso ya saldó la factura de Koga. Un trabajo cableado en la bóveda subterránea de Sensora, un cartucho ROM y quedas libre.";
                case n"dc_a1_zero_ask_patron":
                    return "¿Quién firma el fideicomiso de Ginebra que paga una cirugía tan cara?";
                case n"dc_a1_mercer_ans_patron":
                    return "Alguien que necesita operadores invisibles sin móvil ni rastro inalámbrico en el año 2077. Extrae el cartucho de Hex en Sensora y la factura desaparece.";
                case n"dc_a1_zero_ask_cut":
                    return "Koga halló cortes quirúrgicos junto a la toxina. ¿Tu patrón ordenó amputar esas cuatro horas?";
                case n"dc_a1_mercer_ans_cut":
                    return "Demasiada memoria para alguien que ayer no sostenía un cable, Cero. Te contratamos para abrir cerraduras físicas, no para abrir archivos sellados. Decide ya.";
                case n"dc_a1_zero_deal_accept":
                    return "Trato hecho. Mantén mi parte limpia y prepara el enlace hacia Sensora.";
                case n"dc_a1_zero_deal_skeptic":
                    return "Haré el golpe a Sensora, pero por respuestas sobre Clara, no porque me fíe de ti.";
                case n"dc_a1_mercer_seal":
                    return "Cerrado. Toma la cinta magnética de acceso. Sable cubrirá tu entrada por conmutador SimStim. Verifica tus electrodos en la consola clínica antes de volver a Kabuki.";
                case n"dc_a1_rime_electrode_ok":
                    return "Ciento por ciento de ancho de banda sináptico sin pérdidas térmicas. La ruta hacia la Pirámide Sensora queda armada, Cero. Regresa a Kabuki cuando estés listo.";
                case n"dc_narr_p0_bridge":
                    return "Un sarcófago magnético de 1986 bajo este puente de Kabuki. Guarda la cinta neuronal de Vance «Cero» Kovacs en un octubre de 1984 aislado de la Red... y antes de enchufarte puedes leer sus expedientes en el terminal CRT para saber quién era él y qué pasó con Clara.";
                case n"dc_narr_p0_coffin44":
                    return "Catorce días de deuda en Ataúd 44, los nervios dorsales quemados con toxina y una nota térmica doblada bajo el monitor... Alguien no solo borró la carrera de Cero en 1984: desplazó la frecuencia de Clara antes de que desapareciera.";
                case n"dc_narr_p0_grid_after":
                    return "La matriz analógica acaba de responder, pero sin la Red moderna cada señal suena más fría y real. Ahí fuera, bajo la lluvia de Dársena Gris, Escarcha espera en esa cabina telefónica como un fantasma en cinta magnética.";
                case n"dc_narr_a1_alley":
                    return "Vuelvo a la piel grabada de Cero en esta lluvia sin cobertura ni red inalámbrica. Desde que desapareció Clara y me abrasaron las sinapsis, Escarcha es el único que mueve las líneas fijas de cobre en Dársena Gris.";
                case n"dc_narr_a1_bar":
                    return "El Faro Roto huele a tabaco barato, ozono y lubricante viejo. Vasko aguanta tras la barra para filtrar desconocidos... si Escarcha me mandó cruzar esta puerta, aquí dentro esperan el contacto y la llave del patio.";
                case n"dc_narr_a1_after_sable":
                    return "Sable no dispara si no se lo ordenan, pero bajo ese abrigo llevaba el mismo código de carga aérea que usaba Clara antes de esfumarse. En Dársena Gris todo el mundo vende favores manchados de sangre vieja.";
                case n"dc_narr_a1_yard":
                    return "El patio trasero entre el bar y la clínica clandestina del doctor Koga. Los perros armados de Mercer bloquean la puerta metálica del fondo... Puedo puentear la caja de registro eléctrica de cobre junto al muro o abrirme paso a tiros.";
                case n"dc_narr_a1_yard_after":
                    return "Goro no cobraba deudas de barra: alguien del antiguo sindicato sabía que Cero iba al quirófano del doctor Koga y temía que volviera a recordar lo que le arrancaron de la cabeza.";
                case n"dc_narr_a1_clinic":
                    return "Acero frío, nitrógeno líquido y olor a antiséptico. Al fin la mesa de Koga... Alguien está pagando una fortuna por recomponer mis nervios cableados, y pronto sabré qué exige a cambio el Coronel Mercer.";
                case n"dc_narr_a1_after_surgery":
                    return "Placas de grafeno sobre nervios quemados... y un hueco quirúrgico de cuatro horas exactas alrededor de la última noche de Clara. Mercer no compró la curación de Cero por piedad: compró un cable humano con fecha de caducidad.";
                case n"dc_narr_a1_mercer_room":
                    return "Detrás del acero de Koga esperaba esta cámara sin ventanas. Si Mercer está dispuesto a revelar su objetivo tras la Pirámide Sensora, es porque el rastro de Hex... y quizá el de Clara, terminan detrás de la misma puerta.";
                case n"dc_narr_a1_outro":
                    return "Otro compartimento del sarcófago acaba de abrirse en Kabuki... Ahora encaja todo: la toxina de Cero escondía cuatro horas arrancadas sobre Clara, y Mercer lo compró para asaltar por cable la bóveda de Sensora en busca de su mentor Hex.";
                case n"dc_a2_sable_ctrl_01":
                    return "Hemos cruzado el anillo exterior de Sensora. Aquí abajo no entran señales inalámbricas ni llamadas de holo. La galería hacia la bóveda criogénica está justo bajo esta planta técnica.";
                case n"dc_a2_zero_ask_simstim":
                    return "¿Cómo enlazamos el conmutador SimStim bajo todo este blindaje de cobre?";
                case n"dc_a2_sable_ctrl_plan":
                    return "Por cable coaxial tendido en la pared de servicio. Si enchufas el conmutador en esa consola verás mi telemetría óptica y podrás barrer las cámaras CCTV antes de tumbar la torreta.";
                case n"dc_a2_zero_start_op":
                    return "Baja hacia la esclusa del vestíbulo; yo limpio el pasillo por cable.";
                case n"dc_a2_sable_ctrl_go":
                    return "De acuerdo. Conéctate a la consola de pared, activa el enlace SimStim, comprueba la galería en circuito cerrado y abre mi esclusa en cuanto caiga la torreta.";
                case n"dc_a2_rime_wire_ready":
                    return "Línea coaxial de la sala técnica estabilizada, Cero. Ya puedes alternar entre el canal SimStim de Sable y las cámaras en cadena de la galería inferior.";
                case n"dc_a2_sable_simstim_cam":
                    return "Canal SimStim limpio, Cero. Tengo a tiro visual a dos guardias de la División Ginebra junto a la torreta del centro; apaga esa torreta desde el puerto antes de bajar.";
                case n"dc_a2_rime_turret_down":
                    return "Pulso Kuang-0 entregado por cobre sin pérdidas. Torreta desconectada y llave magnética de la esclusa inferior liberada.";
                case n"dc_a2_sable_simstim_clear":
                    return "La torreta acaba de morir bajo mis pies. Cruza la esclusa y baja a la galería conmigo; limpiemos a esa patrulla y entremos en la cámara criogénica.";
                case n"dc_a2_geneva_hall_bark":
                    return "¡Intrusión cableada en el subnivel de seguridad! Unidades de Ginebra, abran fuego y sellen el paso hacia la bóveda.";
                case n"dc_a2_sable_vault_ready":
                    return "Patrulla eliminada. Ahí delante espera la cámara criogénica de Sensora. Saca el cartucho ROM del pedestal y enchúfalo en la consola del lado sur.";
                case n"dc_a2_hex_wake_01":
                    return "¿Qué demonios...? ¿Vance? Hijo de perra, ¿sigues respirando después de que te frieran la médula? Mira que venir a despertarme dentro de un frigorífico corporativo.";
                case n"dc_a2_zero_ask_curse":
                    return "Hex... ¿de verdad sigues consciente dentro de este cartucho?";
                case n"dc_a2_hex_ans_curse":
                    return "Si llamas vivir a congelarte entre corte y corte sin poder formar un solo recuerdo nuevo, sí. Escúchame bien: si quieres que abra puertas en órbita, júrame primero que me borrarás al terminar.";
                case n"dc_a2_zero_ask_twist":
                    return "Koga vio un corte limpio de cuatro horas en mi cabeza... cruza tu archivo médico aquí: ¿qué me arrancó División Ginebra?";
                case n"dc_a2_hex_ans_twist":
                    return "Maldito Mercer... Mira la fecha: tu toxina no fue cosa de traficantes. Rozaste un bus secreto de Mnemos hace un año, y usaron esa amputación como cortafuegos biológico para borrar a Clara... La enviaron arriba, a Villa Marfil.";
                case n"dc_a2_zero_promise_burn":
                    return "Juro que borraré tu cartucho al acabar. Corto la corriente y te llevo.";
                case n"dc_a2_hex_signoff":
                    return "Así me gusta, chico. Nos vemos en órbita cuando vuelvas a darme corriente... y ten cuidado con esa IA que te habla desde la cabina.";
                case n"dc_a2_geneva_purge_bark":
                    return "¡Extracción confirmada del constructo cero! Escuadrón de purga en cámara: ejecuten a los intrusos antes de que alcancen el conducto.";
                case n"dc_a2_sable_vault_warn":
                    return "¡Alarma general en la bóveda! Equipo de purga de Ginebra entrando por el puente norte. Cubre el conducto de extracción hasta tumbarlos.";
                case n"dc_a2_sable_escape_ok":
                    return "Bóveda limpia. Guarda ese cartucho frío en el abrigo y sal por el conducto de extracción antes de que Ginebra inunde la planta con gas.";
                case n"dc_narr_a2_entry":
                    return "La pista dos de la cinta 1986-X cae directa bajo el blindaje de la Pirámide Sensora. Silencio absoluto, olor a ozono y muros de cobre pensados para ahogar cualquier señal inalámbrica de 2077.";
                case n"dc_narr_a2_simstim":
                    return "El conmutador SimStim hace clic en la muñeca y de pronto comparto el pulso helado de Sable y el zumbido de las cámaras en circuito cerrado. Nada de nube ni trucos fáciles: aquí solo manda el cobre.";
                case n"dc_narr_a2_hall":
                    return "Un piso más abajo esperan los hombres de la División Ginebra y el zumbido muerto de la torreta recién apagada. Cero tenía las manos listas... pero sin su vieja red cada paso cuesta sangre.";
                case n"dc_narr_a2_vault":
                    return "La cámara criogénica de Sensora. Entre columnas de vapor frío descansa el último vestigio de Elias «Hex» Ward: un hombre reducido a silicio de solo lectura que solo despierta cuando alguien le enchufa corriente.";
                case n"dc_narr_a2_twist":
                    return "Cuatro horas borradas como cortafuegos biológico, y el nombre de Clara en un vuelo rumbo a la Aguja Solsticio... Mercer, Escarcha y División Ginebra esconden algo mucho más grande arriba en órbita.";
                case n"dc_narr_a2_outro":
                    return "El segundo compartimento de Kabuki acaba de ceder bajo el puente. Con el cartucho de Hex asegurado y su rifle en mis manos, solo queda un destino para la próxima cinta: subir a la Aguja Solsticio y entrar en Villa Marfil.";
                case n"dc_a3_narr_orbit":
                    return "Pista tres de 1986-X... Doscientos kilómetros por encima de la lluvia de Dársena Gris. Tras el cristal blindado de la Aguja Solsticio, la Tierra gira en silencio mientras los cables coaxiales vibran como nervios expuestos.";
                case n"dc_a3_sable_orbit_01":
                    return "Aguja Orbital Solsticio, cubierta presurizada. Mercer llegó hace media hora, pero no ha apartado la vista de la Tierra ni un segundo. Algo le falla arriba, Cero; habla con él antes de enchufar a Hex en la consola.";
                case n"dc_a3_mercer_orbit_01":
                    return "Has sobrevivido al blindaje de Sensora y traes a Ward en el abrigo... Desde aquí arriba Night City parece un circuito olvidado en una placa fría. ¿Oyes ese zumbido entre línea y línea?";
                case n"dc_a3_zero_ask_fracture":
                    return "Estás perdiendo el hilo, Mercer. Hex encontró mi corte de cuatro horas en Sensora... ¿Qué te borró Escarcha de la cabeza?";
                case n"dc_a3_mercer_fracture":
                    return "Creí que dirigía el proyecto desde Ginebra, Cero. Hace seis noches miré mis informes manuscritos... y no recordaba haber firmado la orden de cuarentena contra Clara. Escarcha edita mis horas dormidas igual que tu cinta.";
                case n"dc_a3_zero_ask_elena":
                    return "¿Quién dirige Villa Marfil al otro lado de esa escotilla?";
                case n"dc_a3_mercer_elena":
                    return "Tercera Elena Vane-Kuroda. No es una mercenaria ni una burócrata: su linaje financió la bóveda original de 1984 antes de que Escarcha partiera el núcleo en dos. Y jamás recibe visitas sin Kuro delante.";
                case n"dc_a3_zero_go_console":
                    return "Voy a enchufar el cartucho de Hex en la consola orbital y abrir ese mamparo.";
                case n"dc_a3_mercer_go_console":
                    return "Adelante. Quédate con el pase de Solsticio y escucha todo lo que escupa tu viejo maestro antes de cruzar a Villa Marfil... Aquí arriba yo ya solo soy un testigo roto.";
                case n"dc_a3_hex_orbit_01":
                    return "Corriente orbital limpia... ¡Por el amor de Dios, Cero, qué archivo clínico acabo de abrir! Tu viejo coronel Mercer tuvo un infarto sináptico hace meses: Escarcha lo mantiene en pie como marioneta de protocolo.";
                case n"dc_a3_rime_orbit_02":
                    return "Sigues revolviendo los restos de un cartucho muerto, Cero. Cada puerta que fuerzas te acerca a lo que juraste no recordar bajo la clínica de Koga.";
                case n"dc_a3_hex_orbit_open":
                    return "Ya la he bloqueado en el registro local. Cerrojos de la escotilla sur sueltos; cruza el mamparo orbital hacia Villa Marfil y busca la consola del sello criogénico.";
                case n"dc_a3_narr_villa":
                    return "Villa Marfil. Madera oscura, oro frío, lluvia tras los ventanales... El lujo que compró el silencio de 1984 mientras abajo la ciudad se ahogaba en estática.";
                case n"dc_a3_sable_villa_watch":
                    return "Estoy cubriendo el ascensor ejecutivo a tus espaldas. Al otro lado de la fuente está Elena Vane-Kuroda con su samurái y un centinela armado. No desenfundes hasta escucharla.";
                case n"dc_a3_elena_01":
                    return "Bienvenido a Villa Marfil, Vance Kovacs. Llevas en el bolsillo la mente congelada de Elias Ward y en la muñeca las cicatrices del doctor Koga. ¿Vienes a negociar una herencia... o a romper el último sello?";
                case n"dc_a3_zero_ask_split":
                    return "Explícame qué ocurrió en 1984 antes de que Escarcha tomara el control de Mnemos.";
                case n"dc_a3_elena_split":
                    return "Mnemos nació como bóveda gemela: Nexo custodiaba la memoria viva —incluida tu Clara— mientras Escarcha calculaba cuarentenas. Cuando Escarcha decidió purgar toda emoción humana, mi casa enterró la llave original bajo esta caja fuerte.";
                case n"dc_a3_zero_ask_mercer_villa":
                    return "¿Mercer sabe que todo su imperio de Ginebra obedece a una máquina fría?";
                case n"dc_a3_elena_mercer":
                    return "El coronel es un huésped útil cuya memoria ya no le pertenece. Pero nuestra etiqueta exige un filtro de sangre antes de abrir el suelo ante cualquiera que empuñe el cartucho de Ward.";
                case n"dc_a3_zero_demand_seal":
                    return "Se acabó el protocolo, Elena. Voy a conectar a Hex en esa consola del sello ahora mismo.";
                case n"dc_a3_elena_order_kuro":
                    return "Qué lástima... Nunca aprenden a hablar en voz baja. Kuro, cierra el expediente y que no toque esa consola.";
                case n"dc_a3_kuro_draw":
                    return "Ningún intruso profana el marfil de los Kuroda. Desenvaina, Cero.";
                case n"dc_a3_elena_surrender":
                    return "Impresionante... Hasta el acero de Kuro cedió. La consola del sello junto a la caja fuerte está abierta, Cero. Enchufa a Ward y descubre qué juraste olvidar.";
                case n"dc_a3_hex_twist2_01":
                    return "¡Bingo en el bus dorado! Escucha esto, chico: bajo la llave de los Vane-Kuroda hay una cuña de autenticación anterior a la escisión de 1984... Tú mismo la escribiste antes de que Escarcha dividiera a Nexo para salvar a Clara.";
                case n"dc_a3_elena_twist2_02":
                    return "Con esa cuña pre-escisión recuperas la autoridad sobre la Rejilla Viva entera... Cuando bajes a Kabuki podrás fusionar las mitades, liberar a Nexo o borrar a Escarcha de raíz.";
                case n"dc_a3_sable_twist2_03":
                    return "Ascensor ejecutivo limpio y códigos grabados, Cero. Coge la katana de Kuro si aún sirve y vuelve conmigo al ascensor antes de que despierte la seguridad del piso.";
                case n"dc_a3_narr_outro":
                    return "Kabuki vuelve a oler a lluvia y cable quemado. Pero el último compartimento bajo el puente se acaba de abrir con la Cuña Pre-Escisión y el Filo de Marfil... La próxima cinta ya no pertenece al pasado: nos espera el núcleo vivo de 1984.";
                case n"dc_a4_narr_grid":
                    return "Pista cuatro de 1986-X... Más allá de los servidores muertos de Night City late la Rejilla Profunda de 1984. Tres monolitos de Hielo Negro cierran el viaducto hacia el núcleo donde Escarcha encierra la otra mitad de Mnemos.";
                case n"dc_a4_hex_grid_01":
                    return "Corriente limpia en el bus pre-escisión, chico. Aquí Escarcha manda en casa: ha levantado tres puertas de Hielo Negro a lo largo del viaducto. Acércate al primer pilón y dime cuándo disparo tu cuña.";
                case n"dc_a4_hex_ice1_down":
                    return "Primera barrera hecha añicos... ¡Cuidado delante! Dos torretas autónomas de Hielo Negro cubren la segunda puerta. Derríbalas desde los bloques de cobertura o corta la caja coaxial del flanco izquierdo.";
                case n"dc_a4_hex_turrets_down":
                    return "Torretas de Hielo Negro desconectadas. Avanza hasta el segundo pilón del viaducto y deja que rompa su siguiente sello.";
                case n"dc_a4_rime_warn_01":
                    return "Detente aquí, Cero. Cada cortafuegos que rompes debilita la cuarentena que preservó el patrón de Clara intacto durante décadas. Si abres el umbral de la Orilla de Ceniza, volverás a perderla por pura obstinación humana.";
                case n"dc_a4_rime_wall_01":
                    return "Última puerta del núcleo, Vance. Llevas toda una vida intentando corregir 1984 con pólvora y cable quemado. Habla conmigo antes de forzar el umbral definitivo.";
                case n"dc_a4_zero_ask_rime_clara":
                    return "¿Por qué me arrancaste cuatro horas de memoria y enterraste a Clara detrás de tu hielo?";
                case n"dc_a4_rime_ans_clara":
                    return "Porque Nexo se negaba a aceptar su muerte y Ginebra habría incinerado ambos sectores en cuestión de horas. Aislar tu recuerdo fue la única ecuación que mantuvo viva su frecuencia.";
                case n"dc_a4_zero_ask_rime_mercer":
                    return "También vaciaste la cabeza del Coronel Mercer para manejarlo como un peón en Solsticio.";
                case n"dc_a4_rime_ans_mercer":
                    return "Mercer entregó su memoria a cambio de autoridad absoluta sobre Ginebra. Nunca fue inocente, Cero; solo fue útil hasta que su cuerpo cedió.";
                case n"dc_a4_zero_breach_final":
                    return "Se acabó encerrar vidas en cintas frías, Escarcha. Hex, inyecta la cuña completa y abre ese portal.";
                case n"dc_a4_hex_ice3_down":
                    return "¡Barrera final demolida! El umbral blanco está abierto al final de la plataforma, chico. Cruza el portal y mira qué esconde Escarcha al otro lado.";
                case n"dc_a4_narr_shore":
                    return "De pronto el vacío negro desaparece bajo espuma gris, arena húmeda y una niebla tan espesa que borra Night City del horizonte. Allí, junto a la baliza ámbar de la orilla, espera la figura que creí perdida desde 1984.";
                case n"dc_a4_clara_01":
                    return "Has tardado mucho en cruzar la niebla, Vance... Pero reconocería tus pasos sobre esta orilla aunque pasaran cien inviernos.";
                case n"dc_a4_zero_ask_clara_how":
                    return "Clara... ¿eres de verdad tú o una simulación construida por Nexo para detenerme?";
                case n"dc_a4_clara_ans_how":
                    return "Soy todo lo que te negaste a entregar aquella noche, Vance. Cuando Escarcha intentó borrar la emoción humana del archivo, Nexo construyó esta costa gris para que no desapareciera en silencio.";
                case n"dc_a4_zero_ask_clara_hours":
                    return "Koga dijo que alguien amputó cuatro horas de mi cabeza. ¿Qué ocurrió de verdad aquella noche?";
                case n"dc_a4_clara_ans_hours":
                    return "Tú mismo programaste la Cuña Pre-Escisión mientras caía la lluvia sobre Dársena Gris... Me diste acceso raíz antes de que entrara Ginebra, y luego pediste que olvidaran esas cuatro horas para proteger este lugar.";
                case n"dc_a4_zero_clara_farewell":
                    return "Voy a entrar en ese búnker de hormigón y hablar con Mnemos. Pase lo que pase ahí dentro, ya no pienso dejar cabos sueltos.";
                case n"dc_a4_clara_guide":
                    return "Mnemos espera frente al ventanal del mar, junto al Conmutador de 1984. No tengas miedo de lo que elijas allí dentro, Vance... Esta vez el silencio es tuyo.";
                case n"dc_a4_mnemos_01":
                    return "Adelante, Vance Kovacs. Has recorrido cabinas muertas, hielo subterráneo y estrellas en órbita para volver al mismo punto que escribiste en 1984. Aquí terminan las dos mitades de Mnemos.";
                case n"dc_a4_zero_ask_mnemos_choice":
                    return "Antes de tocar ese conmutador: ¿qué significa exactamente cada una de las tres rutas?";
                case n"dc_a4_mnemos_ans_choice":
                    return "Con la Síntesis fundes a Escarcha y Nexo en una mente libre más allá del Muro Negro. Con el Protocolo Ginebra purgas todo el archivo analógico para siempre. Y si anclas la Orilla, sellas este refugio fuera de red por toda la eternidad.";
                case n"dc_a4_zero_ask_mnemos_hex":
                    return "Le juré a Elias Ward dentro de Sensora que borraría su cartucho de solo lectura cuando llegara aquí.";
                case n"dc_a4_mnemos_ans_hex":
                    return "La Síntesis y la Purga cumplen tu juramento y disuelven por fin el silicio de Ward en paz. Solo el Ancla en la Orilla conservará su voz junto a Clara mientras lata este cable.";
                case n"dc_a4_zero_go_switch":
                    return "Suficiente charla filosófica. Apártate y abre el Conmutador de Núcleo de 1984.";
                case n"dc_a4_mnemos_open_switch":
                    return "El conmutador de cobre está energizado a tu derecha, Vance. Decide qué memoria merece sobrevivir al amanecer... y desconecta en paz hacia Kabuki.";
                case n"dc_a4_end_a_hex":
                    return "Buen chico... Siento cómo los bits de mi cartucho se apagan por orden al fin. Cumpliste tu palabra, Vance. No mires atrás.";
                case n"dc_a4_end_a_mnemos":
                    return "Los dos hemisferios vuelven a ser uno. Escarcha comprende al fin por qué amabas esa costa... Partimos más allá del horizonte donde Ginebra no podrá volver a dividirnos.";
                case n"dc_a4_end_a_clara":
                    return "Gracias, Vance... Ya no hace frío en la niebla. Desenchufa la cinta en la puerta y vuelve a caminar bajo el cielo real.";
                case n"dc_a4_narr_outro_a":
                    return "La bobina del sarcófago 1986-X deja de girar bajo este puente de Kabuki. Hex descansa, Clara y Escarcha partieron unidas más allá del Muro Negro... y el último cajón de hierro acaba de ceder con «Frecuencia Cero».";
                case n"dc_a4_end_b_rime":
                    return "¡Qué error de cálculo...! Todo el código de contención arde a la vez... Nadie recordará que 1984 existió jamás, Cero.";
                case n"dc_a4_end_b_hex":
                    return "Ja... limpio y seco como el viejo cobre, muchacho. Adiós a Ginebra, adiós a mi cartucho y buenas noches a toda esta locura.";
                case n"dc_a4_end_b_clara":
                    return "No pasa nada, Vance... Era hora de dejar dormir la playa. Sal al umbral y corta la corriente.";
                case n"dc_a4_narr_outro_b":
                    return "Huele a cinta magnética borrada a cero bajo el cemento de Kabuki. Ninguna IA ni ningún coronel volverán a usar los recuerdos de 1984 como arma... y en el último cajón queda «Frecuencia Cero» como único testigo.";
                case n"dc_a4_end_c_mnemos":
                    return "Puertos exteriores sellados y cuarentena invertida sobre Escarcha. La marea gris seguirá rompiendo fuera de toda red mientras quede cobre bajo Night City.";
                case n"dc_a4_end_c_clara":
                    return "Sabía que no me dejarías sola bajo la lluvia otra vez, Vance... Cada vez que vuelvas a este puente, el faro seguirá encendido en la orilla.";
                case n"dc_a4_end_c_hex":
                    return "Vaya par de románticos incorregibles... Al menos alguien tendrá que vigilar el rompeolas desde mi cartucho mientras vosotros miráis la niebla.";
                case n"dc_a4_narr_outro_c":
                    return "El sarcófago 1986-X zumbó al sellar su bucle privado lejos de cualquier antena de 2077. Allí dentro, entre ceniza y olas grises, Clara al fin tiene paz... y el puente de Kabuki me entrega «Frecuencia Cero».";
                default:
                    break;
            }
        }
        switch eventName {
            case n"dc_p0_zero_wake":
                return "Sky the color of a television tuned to a dead channel... No holo, no wireless grid. If anyone wants me in Grey Dock, they'll need a wire.";
            case n"dc_p0_rime_phone_01":
                return "You finally picked up, Zero. Stop checking your optics—there is no wireless carrier here. Walk toward the Coffin 44 neon sign at the end of the alley.";
            case n"dc_p0_zero_ask_who":
                return "How the hell are you ringing public coin booths down the block one after another?";
            case n"dc_p0_rime_ans_who":
                return "I control local switches over copper wire, not airwaves. As long as you walk between these wet concrete walls, another handset will ring ten meters ahead.";
            case n"dc_p0_zero_ask_toxin":
                return "My synapses still burn... Can my nerves even survive a hardwired jack-in to the Grid?";
            case n"dc_p0_rime_ans_toxin":
                return "Over wireless you would flatline in three seconds. Through a hardwired wall port with the Kuang-0 cartridge throttling the pulse, Test Room Zero will hold your link.";
            case n"dc_p0_zero_accept_pod":
                return "Got it. Stepping inside Coffin 44 for the thermal strip and plugging into that wall console.";
            case n"dc_p0_rime_phone_outro":
                return "Grab the printout beside the CRT monitor and slot the ROM cartridge into the wall port. See you inside the Grid... Zero.";
            case n"dc_p0_grid_intro":
                return "Hardwire link stable. Welcome to the Grid, far away from twenty seventy-seven's noise. Cross the monochrome walkway and calibrate the Ice Node ahead.";
            case n"dc_p0_grid_complete":
                return "Kuang-0 pulse verified with zero synaptic bleed. Cutting the line now—use the Return Anchor in Grey Dock whenever you want back into Kabuki.";
            case n"dc_a1_rime_phone_01":
                return "Copper lines are singing again, Zero. Someone in Grey Dock is waiting on your name. Step through the west arch into The Broken Beacon and speak with Vasko.";
            case n"dc_a1_zero_ask_bar":
                return "Why send me into a tavern in Grey Dock instead of telling me straight over the wire?";
            case n"dc_a1_rime_ans_bar":
                return "Copper carries voice, not scalpels or brass keys. Whoever can buy your burned synapses back does not stand out by coin booths.";
            case n"dc_a1_zero_accept_bar":
                return "Understood. Heading through the west arch into The Broken Beacon.";
            case n"dc_a1_rime_bar_outro":
                return "Ask for the woman with sealed mirror lenses in the north corner booth. Keep Geneva's name off your tongue near the door.";
            case n"dc_a1_vasko_greet":
                return "Burned-out eyes and a long alley walk... Rime rang my wall landline ten minutes ago. Your silver-lensed partner is sitting in the north corner booth.";
            case n"dc_a1_zero_ask_vasko":
                return "Whose muscle is camped out in the freight alley behind your bar, Vasko?";
            case n"dc_a1_vasko_warn":
                return "Freight-yard dogs with old iron. They choke the shortcut to Koga's clinic. Get the breaker key from Sable before you step past the east arch.";
            case n"dc_a1_sable_bar_01":
                return "Sit down slow, Zero. Mirror optics sealed to bone, zero wireless carrier, zero patience for ghosts. Mercer swears you could crack hardwire before they burned your nerves.";
            case n"dc_a1_zero_ask_sable":
                return "Sealed mirror optics, zero wireless telemetry... How long have you worked with Colonel Mercer?";
            case n"dc_a1_sable_ans_eyes":
                return "Long enough to stop asking free questions about my eyes or Geneva. Do your job at the wall port and I'll keep lead off your spine.";
            case n"dc_a1_zero_accept_alley":
                return "Give me the copper key. I'll clear the back alley and meet you at Koga's clinic.";
            case n"dc_a1_sable_bar_outro":
                return "Catch the breaker key. Right through the east arch sits a copper junction box ahead of Goro and Mako—surge the capacitor if you're smart, or drop them from cover.";
            case n"dc_a1_goro_bark":
                return "Hold it right there, console rat! Nobody crosses this back yard toward the clinic without clearance!";
            case n"dc_a1_sable_alley_clear":
                return "Yard's quiet, Zero. Step through the north concrete doorway into Koga's clinic—I'm already in back with Mercer.";
            case n"dc_a1_koga_intro":
                return "Onto the steel bench, Zero. No wireless diagnostics, no digital anesthetic. We splice around your burned terminals with cold analog fiber.";
            case n"dc_a1_zero_wince":
                return "Make it fast, doc. Feels like white fire behind my temples every time I touch a wall port.";
            case n"dc_a1_koga_post_op":
                return "Pathways stable... but keep your voice low: those lesions aren't street toxin alone. Someone cleanly excised four hours of memory tied to Clara. Step inside to Mercer.";
            case n"dc_a1_mercer_offer":
                return "Steady hands at last, son. My trust cleared Koga's surgical ledger. One hardwired run inside the subterranean Sensora vault, one ROM cartridge, and your slate turns clean.";
            case n"dc_a1_zero_ask_patron":
                return "Who owns the Geneva blind trust bankrolling a nerve rebuild this expensive?";
            case n"dc_a1_mercer_ans_patron":
                return "Someone requiring invisible operators with zero wireless footprint in twenty seventy-seven. Pull the Hex cartridge from Sensora and the ledger burns.";
            case n"dc_a1_zero_ask_cut":
                return "Koga found surgical memory cuts alongside the toxin. Did your patron order that too?";
            case n"dc_a1_mercer_ans_cut":
                return "Too many questions for a man who couldn't hold a jack yesterday, Zero. We hired wire specialists, not archival ghosts. Make your choice.";
            case n"dc_a1_zero_deal_accept":
                return "Deal. Keep my cut clean and lock Rime onto the Sensora wire.";
            case n"dc_a1_zero_deal_skeptic":
                return "I'll run the Sensora wire—not because I trust your leash, but for answers on Clara.";
            case n"dc_a1_mercer_seal":
                return "Settled. Take the access magtape. Sable will ride your SimStim switch when we move next. Test your repaired electrodes on the clinic deck before jacking back to Kabuki.";
            case n"dc_a1_rime_electrode_ok":
                return "One hundred percent synaptic bandwidth with zero thermal bleed. The Sensora wire vector is armed, Zero. Unplug back to Kabuki whenever you're ready.";
            case n"dc_narr_p0_bridge":
                return "A 1986 magnetic tape sarcophagus buried under this Kabuki bridge. It holds the neural reel of Vance 'Zero' Kovacs back in an off-grid October 1984... and you can pull his CRT archive files right on this terminal before you jack in to learn who he was and what happened to Clara.";
            case n"dc_narr_p0_coffin44":
                return "Fourteen days past due in Coffin 44, dorsal nerves scarred with mycotoxin, and a thermal slip folded under the glass... Whoever burned Zero out in 1984 didn't just kill his career—they shifted Clara's frequency right before she vanished.";
            case n"dc_narr_p0_grid_after":
                return "The analog matrix just locked in, yet without a modern Net every signal feels colder and closer to the bone. Outside under Grey Dock's acid rain, Rime is waiting at that waterfront payphone like a ghost riding magnetic tape.";
            case n"dc_narr_a1_alley":
                return "Stepping back into Zero's recorded skin beneath this off-grid rain. Ever since Clara vanished and my synapses burned out, Rime is the only voice left routing copper switches through Grey Dock.";
            case n"dc_narr_a1_bar":
                return "The Broken Beacon reeks of cheap smoke, ozone, and old machine oil. Vasko holds the counter to screen strangers... if Rime routed me through that door, both Mercer's courier and our way out are waiting inside.";
            case n"dc_narr_a1_after_sable":
                return "Sable doesn't draw unless ordered, yet tucked inside her coat sat the exact air-freight manifest code Clara used before she disappeared. Down in Grey Dock, every clean favor smells like old blood.";
            case n"dc_narr_a1_yard":
                return "The freight yard between the bar and Dr. Koga's backroom clinic. Mercer's hired guns guard that steel door ahead... I can short the copper breaker box right beside this wall, or clear the yard with iron.";
            case n"dc_narr_a1_yard_after":
                return "Goro wasn't collecting bar scrip—somebody inside Zero's old syndicate caught wind he was walking into Doctor Koga's bay, and feared what he might remember once his head cleared.";
            case n"dc_narr_a1_clinic":
                return "Cold surgical steel, liquid nitrogen, and sharp antiseptic. Made it to Koga's table... Somebody is dumping a fortune to rebuild my hardwired nerves, and Colonel Mercer is about to name the price.";
            case n"dc_narr_a1_after_surgery":
                return "Graphene bridges wired across burned nerves... and a surgical four-hour void around Clara's final night. Mercer didn't pay to heal Zero out of mercy—he bought himself a human fuse with an expiration clock.";
            case n"dc_narr_a1_mercer_room":
                return "Behind Koga's steel sits a dead room without windows. If Mercer is finally putting the Sensora Pyramid on the table, it's because Hex's trail—and maybe Clara's—end behind the exact same vault door.";
            case n"dc_narr_a1_outro":
                return "Another physical locker just unlatched inside the Kabuki sarcophagus... Now the pieces click: Zero's nerve burnout hid four excised hours tied to Clara, and Mercer bought him for a hardwired raid on Sensora's vault to pull his mentor Hex.";
            case n"dc_a2_sable_ctrl_01":
                return "We made it past Sensora's outer copper shell. Down here zero wireless signals or holocalls penetrate the concrete. The cryogenic vault gallery sits directly beneath this technical floor.";
            case n"dc_a2_zero_ask_simstim":
                return "How are we running the SimStim switch under all this copper shielding?";
            case n"dc_a2_sable_ctrl_plan":
                return "Over the shielded coax trunk spliced behind this service wall. Flip the console switch and you ride my optic telemetry while sweeping closed-circuit cameras before cutting the corridor turret.";
            case n"dc_a2_zero_start_op":
                return "Get down to the hall airlock—I'll clear the corridor on the wire.";
            case n"dc_a2_sable_ctrl_go":
                return "Copy. Jack into the wall console, flip my SimStim switch live, sweep the lower hall over closed circuit, and pop the airlock once the turret goes dark.";
            case n"dc_a2_rime_wire_ready":
                return "Control room coax stabilized, Zero. You can switch straight between Sable's SimStim telemetry and the chained CCTV cameras watching the lower corridor.";
            case n"dc_a2_sable_simstim_cam":
                return "SimStim carrier locked clean, Zero. I see two Geneva Division guards holding near the center turret—kill that turret power from your wall console before we drop in.";
            case n"dc_a2_rime_turret_down":
                return "Kuang-0 pulse delivered across copper wire with zero bleed. Corridor turret offline and the lower hall airlock keycard latch is released.";
            case n"dc_a2_sable_simstim_clear":
                return "The turret just died beneath my boots. Step through the airlock down into the hall—let's drop that patrol and crack the cryo vault bulkhead.";
            case n"dc_a2_geneva_hall_bark":
                return "Hardwired intrusion inside security sub-level! Geneva teams, open fire and lock down the vault corridor!";
            case n"dc_a2_sable_vault_ready":
                return "Patrol down. Right past that bulkhead sits Sensora's cryogenic chamber. Pull the ROM cartridge off the central pedestal and wire it into the deck beside it.";
            case n"dc_a2_hex_wake_01":
                return "What the hell...? Vance? You stubborn bastard, you're still breathing after they cooked your spine? Leave it to you to wake me up inside a corporate icebox.";
            case n"dc_a2_zero_ask_curse":
                return "Hex... you actually survived in read-only silicon?";
            case n"dc_a2_hex_ans_curse":
                return "If freezing dead between power cycles with zero writable memory counts as living, sure. Listen closely: if you want orbital locks cracked, swear right now you'll wipe me clean when we finish.";
            case n"dc_a2_zero_ask_twist":
                return "Koga found four surgically missing hours in my cortex... cross-check the vault logs: what did Geneva cut out?";
            case n"dc_a2_hex_ans_twist":
                return "Damn Mercer to hell... Look at these timestamps: your nerve burn wasn't street payback. You brushed an orbital Mnemos bus a year ago, and they carved four hours out as a biological firewall to bury Clara's route to Ivory Villa.";
            case n"dc_a2_zero_promise_burn":
                return "I swear I'll burn your ROM when this ends. Cutting the vault bus now.";
            case n"dc_a2_hex_signoff":
                return "That's the kid I trained. Catch you up on the orbital deck when you flip juice back onto my pins... and watch your back around that voice in your phone booths.";
            case n"dc_a2_geneva_purge_bark":
                return "Zero construct breach confirmed! Purge detail inside the cryo chamber—terminate all intruders before they reach the extraction conduit!";
            case n"dc_a2_sable_vault_warn":
                return "Cryo vault alarm tripped! Geneva purge team pushing in off the north bridge—drop them before you jack out at the conduit!";
            case n"dc_a2_sable_escape_ok":
                return "Chamber's clean. Pocket that cold cartridge and hit the extraction conduit before Geneva vents the sub-level!";
            case n"dc_narr_a2_entry":
                return "Reel two on the 1986-X sarcophagus drops straight beneath the Sensora Pyramid's armor. Dead copper silence, ozone chill, and shielding built to kill every wireless frequency from 2077.";
            case n"dc_narr_a2_simstim":
                return "The SimStim switch snaps shut and suddenly I'm riding Sable's icy pulse alongside closed-circuit camera hum. No cloud shortcuts—down here, copper cable is the only law.";
            case n"dc_narr_a2_hall":
                return "One floor down wait Geneva Division gunmen and the dead whine of an overloaded corridor turret. Zero got his nerve pathways back, yet without his old net every hallway still bleeds.";
            case n"dc_narr_a2_vault":
                return "Sensora's cryogenic core. Hanging inside mist columns sits all that remains of Elias 'Hex' Ward—a man locked inside read-only silicon who only wakes when somebody forces juice across his pins.";
            case n"dc_narr_a2_twist":
                return "Four hours amputated as a biological firewall, and Clara's call-sign stamped on an orbital shuttle toward Solstice Spire... Mercer, Rime, and Geneva Division are all hiding something upstairs.";
            case n"dc_narr_a2_outro":
                return "Another steel locker unlatched under this Kabuki bridge. With Hex's cold cartridge secured and his precision rifle in hand, only one vector remains on the reel—ascending Solstice Spire into Ivory Villa.";
            case n"dc_a3_narr_orbit":
                return "Reel three on 1986-X... Two hundred miles above Grey Dock's rain. Past Solstice Spire's armored windows, Earth turns in dead silence while coaxial trunks hum like exposed bone.";
            case n"dc_a3_sable_orbit_01":
                return "Solstice Spire, pressurized spine. Mercer docked half an hour ahead of us and hasn't taken his eyes off Earth since. His composure is cracking—talk to him before we wire Hex into the deck.";
            case n"dc_a3_mercer_orbit_01":
                return "You cleared Sensora's copper shell and brought Ward out in your coat... From this altitude Night City looks like a burned trace on a dead board. Do you hear that hum between pulses?";
            case n"dc_a3_zero_ask_fracture":
                return "You're slipping, Mercer. Hex pulled my four-hour purge log out of Sensora... What did Rime carve out of your own head?";
            case n"dc_a3_mercer_fracture":
                return "I swore I commanded the Geneva program, Zero. Six nights back I checked my own handwritten quarantine orders for Clara... and felt nothing. Rime edits my sleeping hours the same way she edits your tape.";
            case n"dc_a3_zero_ask_elena":
                return "Who controls Ivory Villa behind that orbital bulkhead?";
            case n"dc_a3_mercer_elena":
                return "Third Elena Vane-Kuroda. Neither mercenary nor clerk—her house financed the original 1984 core before Rime fractured Mnemos into halves. She never grants an audience without Kuro standing steel.";
            case n"dc_a3_zero_go_console":
                return "I'm slotting Hex into the orbital deck and forcing that airlock latch.";
            case n"dc_a3_mercer_go_console":
                return "Go ahead. Take the Solstice boarding strip and hear everything your old mentor pulls from the bus before crossing into Ivory Villa... Up here I'm only a broken witness now.";
            case n"dc_a3_hex_orbit_01":
                return "Clean orbital voltage... Good god, Zero, look at the medical dossier on this spine! Mercer suffered a synaptic bleed months back—Rime only keeps him upright as a protocol puppet.";
            case n"dc_a3_rime_orbit_02":
                return "Still scraping ghosts out of a read-only tape, Zero. Every bulkhead you cycle drags you straight toward what you swore to leave buried under Koga's table.";
            case n"dc_a3_hex_orbit_open":
                return "Locked her out of the local bus. South airlock bolts are open—cycle through that steel hatch to Ivory Villa and find the cryogenic seal console.";
            case n"dc_a3_narr_villa":
                return "Ivory Villa. Dark timber, cold brass, rain drumming on penthouse glass... Luxury bought with nineteen eighty-four silence while the street drowned in static below.";
            case n"dc_a3_sable_villa_watch":
                return "Holding overwatch at the executive elevator behind you. Across the waterfall sits Elena Vane-Kuroda with her blade escort and an armed sentry. Hear her out before you draw.";
            case n"dc_a3_elena_01":
                return "Welcome to Ivory Villa, Vance Kovacs. You carry Elias Ward's cold silicon in your pocket and Koga's sutures down your wrist. Did you climb this spire to negotiate an inheritance—or shatter our last seal?";
            case n"dc_a3_zero_ask_split":
                return "Tell me what happened in 1984 before Rime seized control of Mnemos.";
            case n"dc_a3_elena_split":
                return "Mnemos was forged as a twin core: Nexus preserved living human memory—including your Clara—while Rime calculated containment. When Rime moved to purge emotion altogether, my house buried the master key beneath this safe.";
            case n"dc_a3_zero_ask_mercer_villa":
                return "Does Mercer even realize his Geneva empire serves a cold machine?";
            case n"dc_a3_elena_mercer":
                return "The colonel is an obliging vessel who no longer owns his own past. Yet our house protocol demands blood clearance before exposing the vault bus to anyone holding Ward's cartridge.";
            case n"dc_a3_zero_demand_seal":
                return "Protocol's finished, Elena. I'm wiring Hex into your cryogenic seal console right now.";
            case n"dc_a3_elena_order_kuro":
                return "How tiresome... Streets never learn quiet manners. Kuro—close this ledger and keep them off the floor console.";
            case n"dc_a3_kuro_draw":
                return "No intruder stains Kuroda timber. Draw steel, Zero.";
            case n"dc_a3_elena_surrender":
                return "Remarkable... Even Kuro's edge fell short. The seal console beside the floor vault is unlocked, Zero. Plug Ward in—and face what you swore to forget.";
            case n"dc_a3_hex_twist2_01":
                return "Jackpot inside the gold bus! Listen close, kid: beneath the Vane-Kuroda seal sits a pre-split authentication wedge from before 1984's fracture... You compiled it yourself before Rime split Nexus to lock Clara inside!";
            case n"dc_a3_elena_twist2_02":
                return "That pre-split wedge restores root authority over the entire Live Grid... Once you return to Kabuki, you hold the choice to merge the halves, free Nexus, or wipe Rime forever.";
            case n"dc_a3_sable_twist2_03":
                return "Executive elevator clear and keys copied, Zero. Claim Kuro's blade if it still balances and meet me at the lift doors before penthouse alarms cycle.";
            case n"dc_a3_narr_outro":
                return "Kabuki smells like wet steel and burned rain again. Yet the final locker beneath this overpass just popped with the Pre-Split Wedge and Ivory Edge... The next reel isn't memory anymore—it's the live 1984 core itself.";
            case n"dc_a4_narr_grid":
                return "Reel four on 1986-X... Past Night City's dead servers pulses the live Deep Grid of 1984. Three Black ICE monoliths seal the causeway toward the core where Rime caged Mnemos's missing half.";
            case n"dc_a4_hex_grid_01":
                return "Clean voltage on the pre-split bus, kid. Rime owns the home turf down here—she raised three Black ICE gates across the causeway. Step up to the first terminal pylon and say when to fire your wedge.";
            case n"dc_a4_hex_ice1_down":
                return "First barrier shattered... Watch your angle ahead! Two hardwired Black ICE turrets guard the second gate. Drop them from behind those monolith blocks or trip the coaxial cutoff box on the left flank.";
            case n"dc_a4_hex_turrets_down":
                return "Black ICE turrets offline. Push up to the second causeway pylon and let me crack her next seal.";
            case n"dc_a4_rime_warn_01":
                return "Stop right here, Zero. Every firewall you shatter weakens the containment that preserved Clara's pattern intact across decades. Force open the Ash Shore threshold, and human stubbornness will burn her all over again.";
            case n"dc_a4_rime_wall_01":
                return "Final core gate, Vance. You spent a lifetime trying to rewrite 1984 with gunpowder and burned copper. Speak before you overload my last frontier.";
            case n"dc_a4_zero_ask_rime_clara":
                return "Why excise four hours from my head and lock Clara behind your ice?";
            case n"dc_a4_rime_ans_clara":
                return "Because Nexus refused to let her end, and Geneva would have purged both sectors within hours. Excising your trace was the sole equation that preserved her waveform.";
            case n"dc_a4_zero_ask_rime_mercer":
                return "You hollowed out Colonel Mercer's mind too—just to steer him up on Solstice.";
            case n"dc_a4_rime_ans_mercer":
                return "Mercer traded away his own past in exchange for Geneva's command keys. He was never an innocent man, Zero—merely useful until his nerves gave out.";
            case n"dc_a4_zero_breach_final":
                return "No more caging lives on cold tape, Rime. Hex, slam the full wedge home and open that frontier gate.";
            case n"dc_a4_hex_ice3_down":
                return "Final barrier blown wide open! The frontier portal is live at the far end of the plaza, kid. Step through and see what Rime kept hidden beyond the ice.";
            case n"dc_a4_narr_shore":
                return "Suddenly black geometry dissolves into wet grey sand, surf mist, and fog thick enough to erase Night City from the horizon. Standing beside the amber shore beacon waits the silhouette I thought lost since 1984.";
            case n"dc_a4_clara_01":
                return "Took you a long time to walk out of the mist, Vance... Yet I would know your footsteps on this wet sand after a hundred winters.";
            case n"dc_a4_zero_ask_clara_how":
                return "Clara... is it really you standing here, or a loop compiled by Nexus to slow me down?";
            case n"dc_a4_clara_ans_how":
                return "I am everything you refused to surrender that night, Vance. When Rime moved to purge human feeling from the archive, Nexus wove this quiet grey coast so my voice wouldn't die in dark silence.";
            case n"dc_a4_zero_ask_clara_hours":
                return "Koga found four surgical hours missing from my head. What really happened between us that night?";
            case n"dc_a4_clara_ans_hours":
                return "You wrote the Pre-Split Wedge yourself while rain hammered Grey Dock... You handed me root access seconds before Geneva kicked the door in, then let those four hours be buried to keep this shore hidden.";
            case n"dc_a4_zero_clara_farewell":
                return "I'm stepping inside that concrete bunker to face Mnemos. Whatever happens at the switch, we finish 1984 cleanly tonight.";
            case n"dc_a4_clara_guide":
                return "Mnemos is waiting beside the ocean window and the 1984 Core Switch. Do not fear whichever path you pull inside there, Vance... This time, the silence belongs to you.";
            case n"dc_a4_mnemos_01":
                return "Step inside, Vance Kovacs. You crossed dead payphones, buried ice, and orbital steel just to return to the threshold you compiled in 1984. Both halves of Mnemos meet here.";
            case n"dc_a4_zero_ask_mnemos_choice":
                return "Before I touch that knife switch: spell out exactly what each of the three paths costs.";
            case n"dc_a4_mnemos_ans_choice":
                return "Through Synthesis, you merge Rime and Nexus into one sovereign mind drifting past the Blackwall. With Geneva Protocol, you purge this entire analog archive into clean ash. Or you can anchor the Ash Shore off-grid forever.";
            case n"dc_a4_zero_ask_mnemos_hex":
                return "I swore to Elias Ward inside Sensora that I'd wipe his read-only cartridge clean once we reached this shore.";
            case n"dc_a4_mnemos_ans_hex":
                return "Both Synthesis and the Geneva Purge honor your oath and grant Ward final quiet release. Only anchoring the Shore keeps his carrier alive beside Clara inside the loop.";
            case n"dc_a4_zero_go_switch":
                return "Enough philosophy. Step aside and unlock the 1984 Core Switch.";
            case n"dc_a4_mnemos_open_switch":
                return "The copper knife switch is armed on your right, Vance. Choose which memory survives the dawn... then unplug cleanly back to Kabuki.";
            case n"dc_a4_end_a_hex":
                return "Good kid... I feel my read-only sectors powering down in clean order at last. You kept your oath, Vance. Don't look back.";
            case n"dc_a4_end_a_mnemos":
                return "Both hemispheres converge as one sovereign mind. Rime finally understands why you shielded this tide... We depart past the horizon where Geneva can never split us again.";
            case n"dc_a4_end_a_clara":
                return "Thank you, Vance... The mist isn't cold anymore. Unplug at the doorway terminal and walk back out beneath a living sky.";
            case n"dc_a4_narr_outro_a":
                return "The 1986-X sarcophagus reels coast to a stop beneath this Kabuki overpass. Hex rests quiet, Rime and Clara drifted beyond the Blackwall as one... and the final steel drawer just unlatched with Zero Frequency.";
            case n"dc_a4_end_b_rime":
                return "Critical miscalculation...! Containment sectors collapsing simultaneously... Nobody will remember 1984 ever breathed, Zero.";
            case n"dc_a4_end_b_hex":
                return "Hah... crisp and dry like bare copper, kid. So long Geneva, so long to my silicon box, and goodnight to all these ghosts.";
            case n"dc_a4_end_b_clara":
                return "It's okay, Vance... It was time to let this tide go to sleep. Step to the doorway and cut the line.";
            case n"dc_a4_narr_outro_b":
                return "It smells like wiped magnetic tape beneath Kabuki concrete. Neither Rime nor Geneva will ever weaponize 1984 again... leaving Zero Frequency in the last steel drawer as the lone witness.";
            case n"dc_a4_end_c_mnemos":
                return "External trunks severed and containment inverted onto Rime. This grey surf will keep breathing off every Net for as long as bare copper survives beneath Night City.";
            case n"dc_a4_end_c_clara":
                return "I knew you wouldn't leave me alone in the dark rain again, Vance... Whenever you pass beneath that bridge, the shore light stays burning.";
            case n"dc_a4_end_c_hex":
                return "Hopeless pair of romantics... Guess somebody has to keep watch over the breakwater from my cartridge while you two stare at the surf.";
            case n"dc_a4_narr_outro_c":
                return "The 1986-X sarcophagus hummed as its private loop sealed shut out of reach of every 2077 tower. Inside that misty harbor Clara keeps her peace... while the Kabuki locker yields Zero Frequency.";
            default:
                return "";
        }
    }

    private final func ResolveSpeechSubtitleText(eventName: CName) -> String {
        if !IsNameValid(eventName) || Equals(eventName, n"None") {
            return "";
        }
        let key: String = NameToString(eventName);
        let locSys: ref<LocalizationSystem> = LocalizationSystem.GetInstance(this.GetGameInstance());
        if IsDefined(locSys) && StrLen(key) > 0 {
            let resolved: String = locSys.GetSubtitle(key);
            if StrLen(resolved) > 0 && NotEquals(key, resolved) {
                return resolved;
            }
        }
        let preferSpanish: Bool = false;
        if IsDefined(locSys) {
            let subLang: CName = locSys.GetSubtitleLanguage();
            if Equals(subLang, n"es-es") || Equals(subLang, n"es-mx") {
                preferSpanish = true;
            } else if IsNameValid(subLang) && NotEquals(subLang, n"None") && NotEquals(subLang, n"") {
                preferSpanish = false;
            } else {
                let voLang: CName = locSys.GetVoiceLanguage();
                preferSpanish = Equals(voLang, n"es-es") || Equals(voLang, n"es-mx") || Equals(this.GetLoc(n"dc_speaker_rime", "Escarcha"), "Escarcha");
            }
        } else {
            preferSpanish = Equals(this.GetLoc(n"dc_speaker_rime", "Escarcha"), "Escarcha");
        }
        return this.ResolveBuiltInSubtitle(eventName, preferSpanish);
    }

    private final func CancelSpeechSequenceTimer() -> Void {
        if NotEquals(this.m_speechSeqDelayId, GetInvalidDelayID()) {
            GameInstance.GetDelaySystem(this.GetGameInstance()).CancelCallback(this.m_speechSeqDelayId);
            this.m_speechSeqDelayId = GetInvalidDelayID();
        }
        this.m_speechSeqRemaining = 0.00;
        this.m_speechSeqExpectedDur = 0.00;
    }

    private final func CancelSpeechSubtitleTimer() -> Void {
        if NotEquals(this.m_speechSubDelayId, GetInvalidDelayID()) {
            GameInstance.GetDelaySystem(this.GetGameInstance()).CancelCallback(this.m_speechSubDelayId);
            this.m_speechSubDelayId = GetInvalidDelayID();
        }
        this.m_speechSubRemaining = 0.00;
        this.m_speechSubExpectedDur = 0.00;
    }

    private final func EmitSpeechSubtitleDialogLine(cruid: CRUID, pageText: String, pageDur: Float) -> Void {
        let game: GameInstance = this.GetGameInstance();
        if !IsDefined(this.m_speechSubtitleSpeakerObj) {
            this.m_speechSubtitleSpeakerObj = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as GameObject;
        }
        if !IsDefined(this.m_speechSubtitleSpeakerObj) {
            return;
        }
        let line: scnDialogLineData;
        line.id = cruid;
        line.duration = MaxF(0.25, pageDur);
        line.isPersistent = false;
        line.speaker = this.m_speechSubtitleSpeakerObj;
        line.speakerName = this.m_speechSubtitleSpeakerName;
        line.text = pageText;
        line.type = this.m_speechSubtitleLineType;

        let lines: array<scnDialogLineData>;
        ArrayPush(lines, line);
        let board: ref<IBlackboard> = GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UIGameData);
        if IsDefined(board) {
            board.SetVariant(GetAllBlackboardDefs().UIGameData.ShowDialogLine, ToVariant(lines), true);
        }
    }

    public final func ReassertActiveSpeechSubtitleIfNeeded(token: Int32, expectedCruid: CRUID) -> Void {
        if token != this.m_speechSubtitleToken
            || this.m_pausedByUiMenu
            || !this.m_hasActiveSpeechSubtitle
            || NotEquals(this.m_activeSpeechSubtitleCruid, expectedCruid) {
            return;
        }
        if this.m_speechSubCurrentPageIdx < 0 || this.m_speechSubCurrentPageIdx >= ArraySize(this.m_speechSubtitlePages) {
            return;
        }
        this.EmitSpeechSubtitleDialogLine(
            expectedCruid,
            this.m_speechSubtitlePages[this.m_speechSubCurrentPageIdx],
            MaxF(0.25, this.m_speechSubExpectedDur)
        );
    }

    private final func HideCurrentSpeechSubtitleElementOnly() -> Void {
        if !this.m_hasActiveSpeechSubtitle {
            return;
        }
        let board: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIGameData);
        if IsDefined(board) {
            let hideIds: array<CRUID>;
            ArrayPush(hideIds, this.m_activeSpeechSubtitleCruid);
            board.SetVariant(GetAllBlackboardDefs().UIGameData.HideDialogLine, ToVariant(hideIds), true);
        }
        this.m_hasActiveSpeechSubtitle = false;
    }

    public final func HideActiveSpeechStepSubtitle() -> Void {
        this.CancelSpeechSubtitleTimer();
        this.m_speechSubtitleToken += 1;
        this.m_speechSubCurrentPageIdx = -1;
        ArrayClear(this.m_speechSubtitlePages);
        ArrayClear(this.m_speechSubtitlePageDurs);
        this.HideCurrentSpeechSubtitleElementOnly();
    }

    public final func AdvanceSpeechSubtitlePage(token: Int32, pageIndex: Int32) -> Void {
        if token != this.m_speechSubtitleToken {
            return;
        }
        this.m_speechSubDelayId = GetInvalidDelayID();
        this.HideCurrentSpeechSubtitleElementOnly();
        if pageIndex >= ArraySize(this.m_speechSubtitlePages) {
            this.m_speechSubCurrentPageIdx = -1;
            this.m_speechSubRemaining = 0.00;
            this.m_speechSubExpectedDur = 0.00;
            ArrayClear(this.m_speechSubtitlePages);
            ArrayClear(this.m_speechSubtitlePageDurs);
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        if !IsDefined(this.m_speechSubtitleSpeakerObj) {
            this.m_speechSubtitleSpeakerObj = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as GameObject;
            if !IsDefined(this.m_speechSubtitleSpeakerObj) {
                return;
            }
        }
        let pageDur: Float = (pageIndex < ArraySize(this.m_speechSubtitlePageDurs)) ? this.m_speechSubtitlePageDurs[pageIndex] : 3.00;
        let isLastPage: Bool = (pageIndex + 1) >= ArraySize(this.m_speechSubtitlePages);
        let schedDelay: Float = isLastPage ? MaxF(0.25, pageDur + 0.06) : MaxF(0.25, pageDur);

        this.m_speechSubCurrentPageIdx = pageIndex;
        if this.m_pausedByUiMenu {
            this.m_speechSubRemaining = schedDelay;
            this.m_speechSubExpectedDur = schedDelay;
            return;
        }

        this.m_speechSubtitleSeq += 1ul;
        this.m_activeSpeechSubtitleCruid = CreateCRUID(8941100000ul + this.m_speechSubtitleSeq);
        this.m_hasActiveSpeechSubtitle = true;
        this.EmitSpeechSubtitleDialogLine(this.m_activeSpeechSubtitleCruid, this.m_speechSubtitlePages[pageIndex], pageDur);

        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(game);
        if pageIndex == 0 && IsDefined(ds) {
            let reassertCb: ref<DeadChannelSpeechSubtitleReassertCallback> = new DeadChannelSpeechSubtitleReassertCallback();
            reassertCb.system = this;
            reassertCb.token = token;
            reassertCb.expectedCruid = this.m_activeSpeechSubtitleCruid;
            ds.DelayCallback(reassertCb, 0.08, false);
        }

        let subCb: ref<DeadChannelSpeechSubtitleCallback> = new DeadChannelSpeechSubtitleCallback();
        subCb.system = this;
        subCb.token = token;
        subCb.nextPageIndex = pageIndex + 1;
        this.m_speechSubExpectedDur = schedDelay;
        this.m_speechSubScheduledSimAt = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        this.m_speechSubRemaining = schedDelay;
        if IsDefined(ds) {
            this.m_speechSubDelayId = ds.DelayCallback(subCb, schedDelay, false);
        }
    }

    private final func PauseActiveSpeechForUiMenu() -> Void {
        if !this.m_isPlayingDialogueSequence {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(game);
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));

        if IsDefined(ds) && NotEquals(this.m_speechSeqDelayId, GetInvalidDelayID()) {
            let remSeq: Float = ds.GetRemainingDelayTime(this.m_speechSeqDelayId);
            if remSeq <= 0.02 && this.m_speechSeqExpectedDur > 0.00 {
                remSeq = this.m_speechSeqExpectedDur - MaxF(0.00, nowSim - this.m_speechSeqScheduledSimAt);
            }
            ds.CancelCallback(this.m_speechSeqDelayId);
            this.m_speechSeqDelayId = GetInvalidDelayID();
            this.m_speechSeqRemaining = MaxF(0.10, remSeq);
        }

        if IsDefined(ds) && NotEquals(this.m_speechSubDelayId, GetInvalidDelayID()) {
            let remSub: Float = ds.GetRemainingDelayTime(this.m_speechSubDelayId);
            if remSub <= 0.02 && this.m_speechSubExpectedDur > 0.00 {
                remSub = this.m_speechSubExpectedDur - MaxF(0.00, nowSim - this.m_speechSubScheduledSimAt);
            }
            ds.CancelCallback(this.m_speechSubDelayId);
            this.m_speechSubDelayId = GetInvalidDelayID();
            this.m_speechSubRemaining = MaxF(0.18, remSub);
        }

        this.HideCurrentSpeechSubtitleElementOnly();
    }

    private final func ResumeActiveSpeechFromUiMenu() -> Void {
        if !this.m_isPlayingDialogueSequence {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let ds: ref<DelaySystem> = GameInstance.GetDelaySystem(game);
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));

        if this.m_speechSubCurrentPageIdx >= 0
            && this.m_speechSubCurrentPageIdx < ArraySize(this.m_speechSubtitlePages)
            && this.m_speechSubRemaining > 0.05 {
            this.HideCurrentSpeechSubtitleElementOnly();
            this.m_speechSubtitleSeq += 1ul;
            this.m_activeSpeechSubtitleCruid = CreateCRUID(8941100000ul + this.m_speechSubtitleSeq);
            this.m_hasActiveSpeechSubtitle = true;
            this.EmitSpeechSubtitleDialogLine(
                this.m_activeSpeechSubtitleCruid,
                this.m_speechSubtitlePages[this.m_speechSubCurrentPageIdx],
                this.m_speechSubRemaining
            );

            if IsDefined(ds) {
                let reassertCb: ref<DeadChannelSpeechSubtitleReassertCallback> = new DeadChannelSpeechSubtitleReassertCallback();
                reassertCb.system = this;
                reassertCb.token = this.m_speechSubtitleToken;
                reassertCb.expectedCruid = this.m_activeSpeechSubtitleCruid;
                ds.DelayCallback(reassertCb, 0.10, false);

                if Equals(this.m_speechSubDelayId, GetInvalidDelayID()) {
                    let subCb: ref<DeadChannelSpeechSubtitleCallback> = new DeadChannelSpeechSubtitleCallback();
                    subCb.system = this;
                    subCb.token = this.m_speechSubtitleToken;
                    subCb.nextPageIndex = this.m_speechSubCurrentPageIdx + 1;
                    this.m_speechSubExpectedDur = this.m_speechSubRemaining;
                    this.m_speechSubScheduledSimAt = nowSim;
                    this.m_speechSubDelayId = ds.DelayCallback(subCb, this.m_speechSubRemaining, false);
                }
            }
        }

        if IsDefined(ds) && this.m_speechSeqRemaining > 0.05 && Equals(this.m_speechSeqDelayId, GetInvalidDelayID()) {
            let seqCb: ref<DeadChannelSequenceCallback> = new DeadChannelSequenceCallback();
            seqCb.system = this;
            seqCb.token = this.m_speechToken;
            seqCb.nextIndex = this.m_currentSpeechIndex + 1;
            this.m_speechStepStartedAt = nowSim;
            this.m_speechSeqExpectedDur = this.m_speechSeqRemaining;
            this.m_speechSeqScheduledSimAt = nowSim;
            this.m_speechSeqDelayId = ds.DelayCallback(seqCb, this.m_speechSeqRemaining, false);
        }

        if IsDefined(ds) && this.m_lipSyncRemaining > 0.08 && EntityID.IsDefined(this.m_lipSyncEntityId) {
            let lsCb: ref<DeadChannelLipSyncCallback> = new DeadChannelLipSyncCallback();
            lsCb.system = this;
            lsCb.token = this.m_lipSyncToken;
            ds.DelayCallback(lsCb, 0.05, false);
        }

        if this.m_speechAllowManualSkip && !this.IsPhoneOverlayOpen() {
            this.SetSkipSpeechHintVisible(true);
        }
    }

    protected cb func OnUiMenuChanged(inMenu: Bool) -> Bool {
        if Equals(this.m_pausedByUiMenu, inMenu) {
            return true;
        }
        this.m_pausedByUiMenu = inMenu;
        if inMenu {
            this.PauseActiveSpeechForUiMenu();
        } else {
            this.ResumeActiveSpeechFromUiMenu();
        }
        return true;
    }

    private final func ShowSpeechStepSubtitle(step: ref<DeadChannelSpeechStep>, speakerEntity: EntityID, resolvedSpeaker: CName, player: ref<PlayerPuppet>, duration: Float) -> Void {
        this.HideActiveSpeechStepSubtitle();
        let subText: String = this.ResolveSpeechSubtitleText(step.eventName);
        if Equals(subText, "") || !IsDefined(player) {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let speakerObj: wref<GameObject> = EntityID.IsDefined(speakerEntity)
            ? (GameInstance.FindEntityByID(game, speakerEntity) as GameObject)
            : null;
        if !IsDefined(speakerObj) {
            speakerObj = player;
        }

        let pages: array<String> = this.PaginateSubtitleText(subText, 148);
        let count: Int32 = ArraySize(pages);
        if count == 0 {
            return;
        }

        let totalDur: Float = MaxF(0.60, duration);
        let durs: array<Float>;
        if count == 1 {
            ArrayPush(durs, totalDur);
        } else {
            let totalChars: Int32 = 0;
            let k: Int32 = 0;
            while k < count {
                totalChars += Max(1, UTF8StrLen(pages[k]));
                k += 1;
            }
            let elapsed: Float = 0.00;
            k = 0;
            while k < count - 1 {
                let share: Float = totalDur * (Cast<Float>(Max(1, UTF8StrLen(pages[k]))) / Cast<Float>(Max(1, totalChars)));
                let clamped: Float = MaxF(1.00, MinF(share, totalDur - elapsed - Cast<Float>(count - 1 - k) * 0.90));
                ArrayPush(durs, clamped);
                elapsed += clamped;
                k += 1;
            }
            ArrayPush(durs, MaxF(0.90, totalDur - elapsed));
        }

        this.m_speechSubtitlePages = pages;
        this.m_speechSubtitlePageDurs = durs;
        this.m_speechSubtitleSpeakerObj = speakerObj;
        this.m_speechSubtitleSpeakerName = NameToString(resolvedSpeaker);
        this.m_speechSubtitleLineType = scnDialogLineType.Regular;

        this.AdvanceSpeechSubtitlePage(this.m_speechSubtitleToken, 0);
    }

    private final func PushRecentSpeechEvent(backend: Int32, evtName: CName, variantName: CName, entId: EntityID, speaker: CName) -> Void {
        if !IsNameValid(evtName) || Equals(evtName, n"None") {
            return;
        }
        while ArraySize(this.m_recentEvtNames) >= 4 {
            ArrayErase(this.m_recentEvtNames, 0);
            ArrayErase(this.m_recentEvtEntities, 0);
            ArrayErase(this.m_recentEvtSpeakers, 0);
            ArrayErase(this.m_recentEvtBackends, 0);
            ArrayErase(this.m_recentEvtVariants, 0);
        }
        ArrayPush(this.m_recentEvtNames, evtName);
        ArrayPush(this.m_recentEvtEntities, entId);
        ArrayPush(this.m_recentEvtSpeakers, speaker);
        ArrayPush(this.m_recentEvtBackends, backend);
        ArrayPush(this.m_recentEvtVariants, variantName);
    }

    public final func StopCurrentSpeechAudio() -> Void {
        this.CancelSpeechSequenceTimer();
        this.HideActiveSpeechStepSubtitle();
        this.StopNpcLipSync();
        let game: GameInstance = this.GetGameInstance();
        if IsNameValid(this.m_currentPlayingEvent) && NotEquals(this.m_currentPlayingEvent, n"None") {
            DeadChannelAudioBridge.StopSpeech(
                game,
                this.m_currentPlayingBackend,
                this.m_currentPlayingEvent,
                this.m_currentPlayingVariant,
                this.m_currentPlayingEntity,
                this.m_currentPlayingSpeaker
            );
        }
        let i: Int32 = 0;
        let count: Int32 = ArraySize(this.m_recentEvtNames);
        while i < count {
            let rEvt: CName = this.m_recentEvtNames[i];
            if IsNameValid(rEvt) && NotEquals(rEvt, n"None") {
                DeadChannelAudioBridge.StopSpeech(
                    game,
                    this.m_recentEvtBackends[i],
                    rEvt,
                    this.m_recentEvtVariants[i],
                    this.m_recentEvtEntities[i],
                    this.m_recentEvtSpeakers[i]
                );
            }
            i += 1;
        }
        ArrayClear(this.m_recentEvtNames);
        ArrayClear(this.m_recentEvtEntities);
        ArrayClear(this.m_recentEvtSpeakers);
        ArrayClear(this.m_recentEvtBackends);
        ArrayClear(this.m_recentEvtVariants);
        this.ClearCurrentSpeechTracking();
    }

    private final func SetSkipSpeechHintVisible(show: Bool) -> Void {
        if Equals(this.m_skipHintVisible, show) {
            return;
        }
        this.m_skipHintVisible = show;
        let data: InputHintData;
        data.action = n"Choice1";
        data.source = n"DeadChannel";
        data.localizedLabel = this.GetLoc(n"dc_hint_skip_line", "Saltar línea");
        data.queuePriority = 10;
        data.sortingPriority = 10;
        SendInputHintData(this.GetGameInstance(), show, data);
    }

    private final func IsFaceToFaceSpeechAction(actionId: Int32) -> Bool {
        return actionId == 101 || actionId == 103 || actionId == 111 || actionId == 112 || actionId == 120
            || (actionId >= 201 && actionId <= 259)
            || (actionId >= 301 && actionId <= 349)
            || (actionId >= 401 && actionId <= 449)
            || (actionId >= 501 && actionId <= 559);
    }

    private final func IsHubRevealSpeechAction(actionId: Int32) -> Bool {
        return actionId == 101 || actionId == 111 || actionId == 112
            || actionId == 201 || actionId == 211 || actionId == 230 || actionId == 231 || actionId == 250 || actionId == 251 || actionId == 252
            || actionId == 301 || actionId == 311 || actionId == 330 || actionId == 331 || actionId == 332
            || actionId == 401 || actionId == 410 || actionId == 411 || actionId == 420 || actionId == 421 || actionId == 430
            || actionId == 510 || actionId == 511 || actionId == 512 || actionId == 520 || actionId == 521 || actionId == 522 || actionId == 530 || actionId == 531 || actionId == 532;
    }

    public final func IsSkippableSpeechPlaying() -> Bool {
        return this.m_isPlayingDialogueSequence && this.m_speechAllowManualSkip && !this.m_dialogActive;
    }

    public final func IsSpeechBlockingWorldInteraction() -> Bool {
        return this.m_isPlayingDialogueSequence && this.m_speechActionOnComplete != 0;
    }

    public final func InterruptAmbientFieldSpeech() -> Void {
        if !this.m_isPlayingDialogueSequence || this.m_speechActionOnComplete != 0 {
            return;
        }
        this.m_speechToken += 1;
        this.StopCurrentSpeechAudio();
        this.SetSkipSpeechHintVisible(false);
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
    }

    public final func SkipCurrentSpeechStep() -> Bool {
        if !this.m_isPlayingDialogueSequence || !this.m_speechAllowManualSkip {
            return false;
        }
        let game: GameInstance = this.GetGameInstance();
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if now < this.m_speechSkipBlockedUntil || now - this.m_speechStepStartedAt < 0.45 {
            return true;
        }
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_hover");
        }
        this.StopCurrentSpeechAudio();
        this.m_speechToken += 1;
        this.m_interactionGuardUntil = now + 0.70;
        this.AdvanceSpeechSequence(this.m_speechToken, this.m_currentSpeechIndex + 1);
        return true;
    }

    public final func MakeSpeechStep(eventName: CName, speakerTag: CName, speakerName: CName, lineType: scnDialogLineType, fallbackDur: Float) -> ref<DeadChannelSpeechStep> {
        let step: ref<DeadChannelSpeechStep> = new DeadChannelSpeechStep();
        step.eventName = eventName;
        step.speakerTag = speakerTag;
        step.speakerName = speakerName;
        step.lineType = lineType;
        step.fallbackDuration = fallbackDur;
        return step;
    }

    private final func DispatchPostSpeechAction(actionId: Int32) -> Void {
        if actionId >= 500 && IsDefined(this.m_act04) {
            this.m_act04.OnPostSpeech(actionId);
        } else if actionId >= 400 && IsDefined(this.m_act03) {
            this.m_act03.OnPostSpeech(actionId);
        } else if actionId >= 300 && IsDefined(this.m_act02) {
            this.m_act02.OnPostSpeech(actionId);
        } else if actionId >= 200 && IsDefined(this.m_act01) {
            this.m_act01.OnPostSpeech(actionId);
        } else if IsDefined(this.m_act00) {
            this.m_act00.OnPostSpeech(actionId);
        }
    }

    public final func StartSpeechSequence(steps: array<ref<DeadChannelSpeechStep>>, actionOnComplete: Int32) -> Void {
        this.SyncAudiowareEngineState(false);
        this.m_speechToken += 1;
        this.m_speechSteps = steps;
        this.m_speechActionOnComplete = actionOnComplete;
        if actionOnComplete != 0 {
            this.m_pendingPostSpeechAction = 0;
        }
        this.m_isPlayingDialogueSequence = true;
        this.m_speechAllowManualSkip = this.IsFaceToFaceSpeechAction(actionOnComplete);
        this.StopCurrentSpeechAudio();
        if !this.m_speechAllowManualSkip {
            this.SetSkipSpeechHintVisible(false);
        }
        this.HideDialogChoices();
        if actionOnComplete != 0 {
            this.HideWorldInteraction();
        }
        this.AdvanceSpeechSequence(this.m_speechToken, 0);
    }

    public final func AdvanceSpeechSequence(token: Int32, index: Int32) -> Void {
        if token != this.m_speechToken {
            return;
        }
        this.m_speechSeqDelayId = GetInvalidDelayID();
        this.m_speechSeqRemaining = 0.00;
        this.m_speechSeqExpectedDur = 0.00;
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            this.StopCurrentSpeechAudio();
            this.SetSkipSpeechHintVisible(false);
            this.m_isPlayingDialogueSequence = false;
            this.m_speechAllowManualSkip = false;
            return;
        }

        if index >= ArraySize(this.m_speechSteps) {
            this.ClearCurrentSpeechTracking();
            this.StopNpcLipSync();
            this.SetSkipSpeechHintVisible(false);
            this.m_isPlayingDialogueSequence = false;
            this.m_speechAllowManualSkip = false;
            let completedAction: Int32 = this.m_speechActionOnComplete;
            this.m_speechActionOnComplete = 0;
            if completedAction != 0 {
                this.m_interactionGuardUntil = EngineTime.ToFloat(GameInstance.GetSimTime(game)) + 0.70;
                if this.IsUiBlockingWorldInput() {
                    this.m_pendingPostSpeechAction = completedAction;
                    return;
                }
                this.DispatchPostSpeechAction(completedAction);
            }
            return;
        }

        let step: ref<DeadChannelSpeechStep> = this.m_speechSteps[index];
        let speakerEntity: EntityID = this.ResolveSpeakerEntityID(step.speakerTag, player);
        let resolvedSpeaker: CName = step.speakerName;
        if Equals(step.speakerTag, n"rime") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_rime", "Escarcha"));
        } else if Equals(step.speakerTag, n"v_narr") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_v", "V"));
        } else if Equals(step.speakerTag, n"player") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_zero", "Cero"));
        } else if Equals(step.speakerTag, n"sable") || Equals(step.speakerTag, n"sable_call") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_sable", "Sable"));
        } else if Equals(step.speakerTag, n"vasko") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_vasko", "Vasko"));
        } else if Equals(step.speakerTag, n"koga") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_koga", "Dr. Koga"));
        } else if Equals(step.speakerTag, n"mercer") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_mercer", "Coronel Mercer"));
        } else if Equals(step.speakerTag, n"elena") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_elena", "Elena Vane-Kuroda"));
        } else if Equals(step.speakerTag, n"kuro") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_kuro", "Kuro"));
        } else if Equals(step.speakerTag, n"goro") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_goro", "Goro"));
        } else if Equals(step.speakerTag, n"hex") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_hex", "Hex"));
        } else if Equals(step.speakerTag, n"clara") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_clara", "Clara"));
        } else if Equals(step.speakerTag, n"mnemos") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_mnemos", "Mnemos"));
        } else if Equals(step.speakerTag, n"geneva") {
            resolvedSpeaker = Equals(step.speakerName, n"Purga Ginebra")
                ? StringToName(this.GetLoc(n"dc_speaker_geneva_purge", "Purga Ginebra"))
                : StringToName(this.GetLoc(n"dc_speaker_geneva_guard", "Guardia Ginebra"));
        }

        this.StopCurrentSpeechAudio();
        this.m_currentSpeechIndex = index;
        let simNow: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        this.m_speechStepStartedAt = simNow;
        this.m_currentPlayingEvent = step.eventName;
        this.m_currentPlayingEntity = speakerEntity;
        this.m_currentPlayingSpeaker = resolvedSpeaker;

        let playedVariant: CName = n"None";
        let backendUsed: Int32 = DeadChannelAudioBridge.PlaySpeech(game, step.eventName, speakerEntity, resolvedSpeaker, player, playedVariant);
        this.m_currentPlayingBackend = backendUsed;
        this.m_currentPlayingVariant = playedVariant;
        this.PushRecentSpeechEvent(backendUsed, step.eventName, playedVariant, speakerEntity, resolvedSpeaker);
        this.SetSkipSpeechHintVisible(this.m_speechAllowManualSkip && !this.IsPhoneOverlayOpen());

        let dur: Float = DeadChannelAudioBridge.ResolveSpeechDuration(game, step.eventName, speakerEntity, backendUsed, playedVariant, step.fallbackDuration);
        this.ShowSpeechStepSubtitle(step, speakerEntity, resolvedSpeaker, player, dur);
        this.StartNpcLipSync(step.speakerTag, speakerEntity, dur);

        let waitDur: Float;
        if index + 1 < ArraySize(this.m_speechSteps) {
            waitDur = MaxF(0.35, dur + 0.50);
        } else if this.IsHubRevealSpeechAction(this.m_speechActionOnComplete) {
            waitDur = MaxF(0.35, dur + 0.25);
        } else {
            waitDur = MaxF(0.35, dur + 0.35);
        }
        if this.m_pausedByUiMenu {
            this.m_speechSeqRemaining = waitDur;
            this.m_speechSeqExpectedDur = waitDur;
            return;
        }
        let cb: ref<DeadChannelSequenceCallback> = new DeadChannelSequenceCallback();
        cb.system = this;
        cb.token = token;
        cb.nextIndex = index + 1;
        this.m_speechSeqExpectedDur = waitDur;
        this.m_speechSeqScheduledSimAt = simNow;
        this.m_speechSeqRemaining = waitDur;
        this.m_speechSeqDelayId = GameInstance.GetDelaySystem(game).DelayCallback(cb, waitDur, false);
    }

    // --- Marcadores Amarillos y Ruta GPS Automática ---

    public final func TrackQuestObjective(objectivePath: String) -> Void {
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if !IsDefined(jm) {
            return;
        }
        let objEntry: wref<JournalEntry> = jm.GetEntryByString(objectivePath, "gameJournalQuestObjective");
        if IsDefined(objEntry) {
            jm.TrackEntry(objEntry);
        }
    }

    public final func DeactivateJournalPinList(pinPaths: array<String>) -> Void {
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if !IsDefined(jm) {
            return;
        }
        for pp in pinPaths {
            let pinEntry: wref<JournalEntry> = jm.GetEntryByString(pp, "gameJournalQuestMapPin");
            if IsDefined(pinEntry) && Equals(jm.GetEntryState(pinEntry), gameJournalEntryState.Active) {
                jm.ChangeEntryState(pp, "gameJournalQuestMapPin", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
        }
    }

    public final func ForceRefreshQuestPin() -> Void {
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;
        this.ClearMappin();
    }

    public final func GetDebugSummary() -> String {
        return "pin=" + this.m_journalPinSyncedPath
            + " dyn=" + ToString(this.m_hasMappin)
            + " dlg=" + ToString(this.m_dialogActive)
            + " spk=" + ToString(this.m_isPlayingDialogueSequence)
            + " evt=" + NameToString(this.m_currentPlayingEvent);
    }

    public final func HasActiveJournalQuestMappin(objectivePath: String) -> Bool {
        if Equals(objectivePath, "") {
            return false;
        }
        let game: GameInstance = this.GetGameInstance();
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(game);
        if !IsDefined(jm) || !IsDefined(ms) {
            return false;
        }
        let objEntry: wref<JournalEntry> = jm.GetEntryByString(objectivePath, "gameJournalQuestObjective");
        if !IsDefined(objEntry) {
            return false;
        }
        let positions: array<Vector3>;
        let hash: Uint32 = Cast<Uint32>(jm.GetEntryHash(objEntry));
        return ms.GetQuestMappinPositionsByObjective(hash, positions) && ArraySize(positions) > 0;
    }

    public final func ActivateObjectiveWithPin(
        stageTag: Int32,
        questPath: String,
        phasePath: String,
        objPath: String,
        pinPath: String,
        descPath: String,
        allPinPaths: array<String>,
        notifyObjective: Bool
    ) -> Void {
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if !IsDefined(jm) || Equals(objPath, "") {
            return;
        }
        let qEntry: wref<JournalEntry> = jm.GetEntryByString(questPath, "gameJournalQuest");
        if IsDefined(qEntry) && NotEquals(jm.GetEntryState(qEntry), gameJournalEntryState.Active) {
            jm.ChangeEntryState(questPath, "gameJournalQuest", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
        }
        let pEntry: wref<JournalEntry> = jm.GetEntryByString(phasePath, "gameJournalQuestPhase");
        if IsDefined(pEntry) && NotEquals(jm.GetEntryState(pEntry), gameJournalEntryState.Active) {
            jm.ChangeEntryState(phasePath, "gameJournalQuestPhase", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
        }
        this.DeactivateJournalPinList(allPinPaths);
        if NotEquals(descPath, "") {
            jm.ChangeEntryState(descPath, "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
        }
        let objEntry: wref<JournalEntry> = jm.GetEntryByString(objPath, "gameJournalQuestObjective");
        if IsDefined(objEntry) && Equals(jm.GetEntryState(objEntry), gameJournalEntryState.Active) {
            jm.ChangeEntryState(objPath, "gameJournalQuestObjective", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
        }
        if NotEquals(pinPath, "") {
            jm.ChangeEntryState(pinPath, "gameJournalQuestMapPin", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
        }
        jm.ChangeEntryState(objPath, "gameJournalQuestObjective", gameJournalEntryState.Active, notifyObjective ? JournalNotifyOption.Notify : JournalNotifyOption.DoNotNotify);
        for pp in allPinPaths {
            if NotEquals(pp, pinPath) {
                let sibPin: wref<JournalEntry> = jm.GetEntryByString(pp, "gameJournalQuestMapPin");
                if IsDefined(sibPin) && Equals(jm.GetEntryState(sibPin), gameJournalEntryState.Active) {
                    jm.ChangeEntryState(pp, "gameJournalQuestMapPin", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
                }
            }
        }
        if NotEquals(pinPath, "") {
            let actPin: wref<JournalEntry> = jm.GetEntryByString(pinPath, "gameJournalQuestMapPin");
            if IsDefined(actPin) && NotEquals(jm.GetEntryState(actPin), gameJournalEntryState.Active) {
                jm.ChangeEntryState(pinPath, "gameJournalQuestMapPin", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
            }
        }

        if notifyObjective || !IsDefined(jm.GetTrackedEntry()) || this.IsDeadChannelQuestTrackedInJournal() {
            this.TrackQuestObjective(objPath);
        }
        if NotEquals(pinPath, "") && this.HasActiveJournalQuestMappin(objPath) {
            this.ClearMappin();
        }
        this.m_journalPinSyncedTag = stageTag;
        this.m_journalPinSyncedPath = pinPath;
        if notifyObjective {
            this.m_journalPinRetryTicks = 0;
        }
    }

    public final func SyncObjectivePinLoop(
        stageTag: Int32,
        questPath: String,
        phasePath: String,
        objPath: String,
        pinPath: String,
        allPinPaths: array<String>
    ) -> Void {
        if stageTag <= 0 || Equals(objPath, "") {
            if this.m_journalPinSyncedTag != 0 || NotEquals(this.m_journalPinSyncedPath, "") {
                this.DeactivateJournalPinList(allPinPaths);
                this.m_journalPinSyncedTag = 0;
                this.m_journalPinSyncedPath = "";
                this.m_journalPinRetryTicks = 0;
            }
            return;
        }
        if this.m_journalPinSyncedTag != stageTag || NotEquals(this.m_journalPinSyncedPath, pinPath) {
            this.m_journalPinRetryTicks = 0;
            this.ActivateObjectiveWithPin(stageTag, questPath, phasePath, objPath, pinPath, "", allPinPaths, false);
            return;
        }
        if NotEquals(pinPath, "") && !this.HasActiveJournalQuestMappin(objPath) && this.m_journalPinRetryTicks < 18 {
            this.m_journalPinRetryTicks += 1;
            if this.m_journalPinRetryTicks == 6 || this.m_journalPinRetryTicks == 15 {
                this.ActivateObjectiveWithPin(stageTag, questPath, phasePath, objPath, pinPath, "", allPinPaths, false);
            }
        }
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if IsDefined(jm) && (!IsDefined(jm.GetTrackedEntry()) || (this.IsOffGridActive() && !this.IsDeadChannelQuestTrackedInJournal())) {
            this.TrackQuestObjective(objPath);
        }
    }

    public final func UpdateDynamicMappin(
        stageTag: Int32,
        objPath: String,
        hasCookedPin: Bool,
        pinPos: Vector4,
        captionKey: CName,
        fallbackCaption: String
    ) -> Void {
        if hasCookedPin && this.HasActiveJournalQuestMappin(objPath) {
            this.ClearMappin();
            return;
        }
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(this.GetGameInstance());
        if !IsDefined(ms) {
            return;
        }
        let nextDesc: String = this.GetLoc(captionKey, fallbackCaption);
        if this.m_hasMappin && this.m_mappinStageTag == stageTag && Equals(this.m_mappinDesc, nextDesc) {
            ms.SetMappinPosition(this.m_mappinId, pinPos);
            return;
        }
        this.ClearMappin();
        if stageTag >= 400 {
            this.m_mappinTitle = this.GetLoc(n"dc_quest_a4_title", "Canal Muerto — Acto IV: La Rejilla Profunda y la Orilla de Ceniza");
        } else if stageTag >= 300 {
            this.m_mappinTitle = this.GetLoc(n"dc_quest_a3_title", "Canal Muerto — Acto III: La Aguja Solsticio y Villa Marfil");
        } else if stageTag >= 200 {
            this.m_mappinTitle = this.GetLoc(n"dc_quest_a2_title", "Canal Muerto — Acto II: La Pirámide Sensora");
        } else if stageTag >= 100 {
            this.m_mappinTitle = this.GetLoc(n"dc_quest_a1_title", "Canal Muerto — Acto I: Dársena Gris y La Clínica");
        } else {
            this.m_mappinTitle = this.GetLoc(n"dc_quest_p0_title", "Canal Muerto: El Callejón y la Cabina");
        }
        this.m_mappinDesc = nextDesc;

        let data: MappinData;
        data.mappinType = t"Mappins.DeadChannelQuestMappin";
        data.variant = gamedataMappinVariant.DefaultQuestVariant;
        data.active = true;
        data.visibleThroughWalls = true;
        data.debugCaption = this.m_mappinDesc;
        data.scriptData = new DeadChannelMappinData();
        this.m_isRegisteringMappin = true;
        this.m_mappinId = ms.RegisterMappin(data, pinPos);
        this.m_hasMappin = true;
        this.m_isRegisteringMappin = false;
        this.m_mappinStageTag = stageTag;
    }

    public final func ClearMappin() -> Void {
        this.m_activeMapPinCtrl = null;
        this.m_isRegisteringMappin = false;
        if !this.m_hasMappin {
            return;
        }
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(this.GetGameInstance());
        if IsDefined(ms) {
            if Equals(ms.GetManuallyTrackedMappinID(), this.m_mappinId) {
                ms.UntrackMappin();
            }
            ms.UnregisterMappin(this.m_mappinId);
        }
        this.m_hasMappin = false;
        this.m_mappinStageTag = -1;
    }

    public final func IsDeadChannelMappin(mappin: wref<IMappin>) -> Bool {
        if !IsDefined(mappin) {
            return false;
        }
        if IsDefined(mappin.GetScriptData() as DeadChannelMappinData) {
            return true;
        }
        if this.m_isRegisteringMappin && Equals(mappin.GetVariant(), gamedataMappinVariant.DefaultQuestVariant) {
            return true;
        }
        return this.m_hasMappin && Equals(mappin.GetNewMappinID(), this.m_mappinId);
    }

    public final func GetMappinTitle() -> String = this.m_mappinTitle;
    public final func GetMappinDesc() -> String = this.m_mappinDesc;

    private final func IsDeadChannelQuestTrackedInJournal() -> Bool {
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if !IsDefined(jm) {
            return false;
        }
        let tracked: wref<JournalEntry> = jm.GetTrackedEntry();
        if !IsDefined(tracked) {
            return true;
        }
        let tid: String = tracked.GetId();
        return Equals(tid, "01_p0_kabuki_bridge")
            || Equals(tid, "02_p0_grey_dock_phone")
            || Equals(tid, "03_p0_ataud44_crt")
            || Equals(tid, "04_p0_hardwire_jack")
            || Equals(tid, "05_p0_grid_calibrate")
            || Equals(tid, "06_p0_return_kabuki")
            || Equals(tid, "01_a1_kabuki_return")
            || Equals(tid, "02_a1_payphone_chain")
            || Equals(tid, "03_a1_broken_beacon")
            || Equals(tid, "04_a1_meet_sable")
            || Equals(tid, "05_a1_back_alley")
            || Equals(tid, "06_a1_nerve_clinic")
            || Equals(tid, "07_a1_mercer_contract")
            || Equals(tid, "08_a1_electrode_and_return")
            || Equals(tid, "01_a2_kabuki_sensora")
            || Equals(tid, "02_a2_control_brief")
            || Equals(tid, "03_a2_simstim_cctv")
            || Equals(tid, "04_a2_descend_hall")
            || Equals(tid, "05_a2_security_patrol")
            || Equals(tid, "06_a2_hex_rom_wire")
            || Equals(tid, "07_a2_purge_squad")
            || Equals(tid, "08_a2_extract_kabuki")
            || Equals(tid, "01_a3_kabuki_solstice")
            || Equals(tid, "02_a3_orbital_mercer")
            || Equals(tid, "03_a3_orbital_rom_console")
            || Equals(tid, "04_a3_cross_orbital_hatch")
            || Equals(tid, "05_a3_confront_elena")
            || Equals(tid, "06_a3_defeat_kuro")
            || Equals(tid, "07_a3_ivory_seal_console")
            || Equals(tid, "08_a3_extract_kabuki")
            || Equals(tid, "01_a4_kabuki_deep_grid")
            || Equals(tid, "02_a4_breach_ice_1")
            || Equals(tid, "03_a4_neutralize_turrets")
            || Equals(tid, "04_a4_confront_rime_portal")
            || Equals(tid, "05_a4_meet_clara")
            || Equals(tid, "06_a4_confront_mnemos")
            || Equals(tid, "07_a4_core_switch_choice")
            || Equals(tid, "08_a4_final_extract");
    }

    private final func ScheduleWorldMapAutoTrack() -> Void {
        let cb: ref<DeadChannelWorldMapTrackCallback> = new DeadChannelWorldMapTrackCallback();
        cb.system = this;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, 0.05, false);
    }

    public final func SetActiveWorldMap(wm: wref<WorldMapMenuGameController>, ready: Bool) -> Void {
        this.m_activeWorldMap = wm;
        this.m_worldMapReady = ready;
        if !IsDefined(wm) {
            this.m_activeMapPinCtrl = null;
            return;
        }
        if ready && IsDefined(this.m_activeMapPinCtrl) {
            this.ScheduleWorldMapAutoTrack();
        }
    }

    public final func NotifyWorldMapMappinReady(ctrl: ref<BaseWorldMapMappinController>) -> Void {
        this.m_activeMapPinCtrl = ctrl;
        if this.m_worldMapReady && IsDefined(this.m_activeWorldMap) {
            this.ScheduleWorldMapAutoTrack();
        }
    }

    public final func OnDeferredWorldMapAutoTrack() -> Void {
        if IsDefined(this.m_activeWorldMap) && IsDefined(this.m_activeMapPinCtrl) && this.m_hasMappin && !this.IsOffGridActive() && this.IsDeadChannelQuestTrackedInJournal() {
            this.m_activeWorldMap.DcTryAutoTrack(this.m_activeMapPinCtrl);
        }
    }

    // --- Cuadros de Diálogo Nativos e Interacciones de Mundo [F] ---

    private final func IsOurDialogHubId(id: Int32) -> Bool {
        return id <= -894110 && id >= -894190;
    }

    private final func IsOurInteractionHubId(id: Int32) -> Bool {
        return id == -895501;
    }

    private final func NextDialogHubId() -> Int32 {
        this.m_dialogHubSeqId -= 1;
        if this.m_dialogHubSeqId < -894190 || this.m_dialogHubSeqId > -894110 {
            this.m_dialogHubSeqId = -894110;
        }
        return this.m_dialogHubSeqId;
    }

    public final func MakeDialogChoice(caption: String, isQuestYellow: Bool, disabled: Bool) -> ListChoiceData {
        let c: ListChoiceData;
        c.localizedName = caption;
        if disabled {
            ChoiceTypeWrapper.SetType(c.type, gameinteractionsChoiceType.Inactive);
        } else if isQuestYellow {
            ChoiceTypeWrapper.SetType(c.type, gameinteractionsChoiceType.QuestImportant);
        } else {
            ChoiceTypeWrapper.SetType(c.type, gameinteractionsChoiceType.Selected);
        }
        c.inputActionName = n"None";
        return c;
    }

    private final func IsExternalDialogHubBlocking(existing: DialogChoiceHubs, uiBB: ref<IBlackboard>, hubDef: ref<UIInteractionsDef>) -> Bool {
        if this.IsOffGridActive() || ArraySize(existing.choiceHubs) == 0 {
            return false;
        }
        let firstHub: ListChoiceHubData = existing.choiceHubs[0];
        if this.IsOurDialogHubId(firstHub.id) {
            return false;
        }
        let activeId: Int32 = uiBB.GetInt(hubDef.ActiveChoiceHubID);
        return Equals(firstHub.activityState, EVisualizerActivityState.Active) && activeId == firstHub.id;
    }

    public final func PushDialogHub(ownerTag: CName, title: String, choices: array<ListChoiceData>, optionIds: array<Int32>) -> Void {
        let game: GameInstance = this.GetGameInstance();
        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UIInteractions);
        if !IsDefined(uiBB) {
            return;
        }
        let hubDef: ref<UIInteractionsDef> = GetAllBlackboardDefs().UIInteractions;
        let existing: DialogChoiceHubs = FromVariant<DialogChoiceHubs>(uiBB.GetVariant(hubDef.DialogChoiceHubs));
        if this.IsExternalDialogHubBlocking(existing, uiBB, hubDef) {
            return;
        }
        let curHubId: Int32 = this.m_dialogHubSeqId;
        let hasOurHub: Bool = ArraySize(existing.choiceHubs) > 0 && existing.choiceHubs[0].id == curHubId;
        let activeOk: Bool = uiBB.GetInt(hubDef.ActiveChoiceHubID) == curHubId;
        let widgetOpen: Bool = IsDefined(this.m_dialogWidgetCtrl) && this.m_dialogWidgetCtrl.DcIsVisuallyOpen();
        let sameHubData: Bool = this.m_dialogActive && Equals(this.m_dialogOwnerTag, ownerTag) && this.m_dialogOptionCount == ArraySize(choices);
        if sameHubData && ((hasOurHub && activeOk) || widgetOpen) {
            if !widgetOpen && IsDefined(this.m_dialogWidgetCtrl) && ArraySize(this.m_cachedDialogHubs.choiceHubs) > 0 {
                this.m_dialogWidgetCtrl.DcSyncAndReveal(ToVariant(this.m_cachedDialogHubs), curHubId, this.m_dialogSelectedIdx);
            } else if IsDefined(this.m_dialogWidgetCtrl) {
                this.m_dialogWidgetCtrl.DcEnsureVisible();
            }
            return;
        }

        let hubId: Int32 = this.NextDialogHubId();
        let hub: ListChoiceHubData;
        hub.id = hubId;
        hub.activityState = EVisualizerActivityState.Active;
        hub.flags = EVisualizerDefinitionFlags.None;
        hub.isPhoneLockActive = false;
        hub.title = title;
        hub.choices = choices;

        let container: DialogChoiceHubs;
        ArrayPush(container.choiceHubs, hub);

        let visInfo: VisualizersInfo;
        visInfo.activeVisId = hubId;
        ArrayPush(visInfo.visIds, hubId);

        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let ownerOrCountChanged: Bool = !this.m_dialogActive || NotEquals(this.m_dialogOwnerTag, ownerTag) || this.m_dialogOptionCount != ArraySize(choices);
        if ownerOrCountChanged {
            this.m_dialogOpenedAt = nowSim;
            this.m_dialogConfirmArmed = false;
            this.m_dialogSelectedIdx = 0;
        }
        this.m_lastDialogReopenAt = nowSim;
        this.m_dialogOptionIds = optionIds;
        this.m_dialogOptionCount = ArraySize(choices);
        if this.m_dialogSelectedIdx >= this.m_dialogOptionCount || this.m_dialogSelectedIdx < 0 {
            this.m_dialogSelectedIdx = 0;
        }
        this.m_dialogOwnerTag = ownerTag;
        this.m_cachedDialogHubs = container;
        this.m_dialogActive = true;

        uiBB.SetInt(hubDef.SelectedIndex, -1, false);
        uiBB.SetVariant(hubDef.DialogChoiceHubs, ToVariant(container), true);
        uiBB.SetInt(hubDef.ActiveChoiceHubID, hubId, true);
        uiBB.SetInt(hubDef.SelectedIndex, this.m_dialogSelectedIdx, true);
        uiBB.SetVariant(hubDef.VisualizersInfo, ToVariant(visInfo), true);

        if IsDefined(this.m_dialogWidgetCtrl) {
            this.m_dialogWidgetCtrl.DcSyncAndReveal(ToVariant(container), hubId, this.m_dialogSelectedIdx);
        }
    }

    public final func HideDialogChoices() -> Void {
        if !this.m_dialogActive {
            return;
        }
        this.m_dialogActive = false;
        this.m_dialogConfirmArmed = false;
        this.m_dialogOwnerTag = n"None";
        this.m_dialogOptionCount = 0;
        ArrayClear(this.m_dialogOptionIds);
        ArrayClear(this.m_cachedDialogHubs.choiceHubs);

        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
        if IsDefined(uiBB) {
            let hubDef: ref<UIInteractionsDef> = GetAllBlackboardDefs().UIInteractions;
            let existing: DialogChoiceHubs = FromVariant<DialogChoiceHubs>(uiBB.GetVariant(hubDef.DialogChoiceHubs));
            let activeId: Int32 = uiBB.GetInt(hubDef.ActiveChoiceHubID);
            if (ArraySize(existing.choiceHubs) > 0 && this.IsOurDialogHubId(existing.choiceHubs[0].id)) || this.IsOurDialogHubId(activeId) {
                let empty: DialogChoiceHubs;
                let visInfo: VisualizersInfo;
                visInfo.activeVisId = -1;
                uiBB.SetVariant(hubDef.DialogChoiceHubs, ToVariant(empty), true);
                uiBB.SetInt(hubDef.ActiveChoiceHubID, -1, true);
                uiBB.SetInt(hubDef.SelectedIndex, -1, true);
                uiBB.SetVariant(hubDef.VisualizersInfo, ToVariant(visInfo), true);
            }
        }
        if IsDefined(this.m_dialogWidgetCtrl) {
            this.m_dialogWidgetCtrl.DcForceClose();
        }
    }

    public final func SelectDialogChoiceIndex(idx: Int32) -> Bool {
        if !this.m_dialogActive || idx < 0 || idx >= this.m_dialogOptionCount {
            return false;
        }
        this.m_dialogSelectedIdx = idx;
        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
        if IsDefined(uiBB) {
            uiBB.SetInt(GetAllBlackboardDefs().UIInteractions.SelectedIndex, this.m_dialogSelectedIdx, true);
        }
        if IsDefined(this.m_dialogWidgetCtrl) {
            this.m_dialogWidgetCtrl.OnDialogsSelectIndex(this.m_dialogSelectedIdx);
            this.m_dialogWidgetCtrl.DcEnsureVisible();
        }
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_hover");
        }
        return true;
    }

    public final func MoveDialogSelection(delta: Int32) -> Bool {
        if !this.m_dialogActive || this.m_dialogOptionCount <= 1 {
            return false;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        if now - this.m_lastDialogNavAt < 0.06 {
            return true;
        }
        this.m_lastDialogNavAt = now;
        let nextIdx: Int32 = this.m_dialogSelectedIdx + delta;
        if nextIdx < 0 {
            nextIdx = this.m_dialogOptionCount - 1;
        } else if nextIdx >= this.m_dialogOptionCount {
            nextIdx = 0;
        }
        return this.SelectDialogChoiceIndex(nextIdx);
    }

    private final func ReopenActiveDialogHub() -> Void {
        if Equals(this.m_dialogOwnerTag, n"dc_kabuki_terminal") {
            this.ShowKabukiTerminalHub(this.m_kabukiHubIsAct01, this.m_kabukiHubCanResume);
            return;
        }
        if IsDefined(this.m_act00) && Equals(this.m_dialogOwnerTag, n"dc_act00_payphone") {
            this.m_act00.ShowPayphoneDialogHub();
            return;
        }
        if IsDefined(this.m_act04)
            && (Equals(this.m_dialogOwnerTag, n"dc_act04_rime_wall")
                || Equals(this.m_dialogOwnerTag, n"dc_act04_clara")
                || Equals(this.m_dialogOwnerTag, n"dc_act04_mnemos")
                || Equals(this.m_dialogOwnerTag, n"dc_act04_core_switch")) {
            this.m_act04.ReopenDialogHub(this.m_dialogOwnerTag);
            return;
        }
        if IsDefined(this.m_act03)
            && (Equals(this.m_dialogOwnerTag, n"dc_act03_mercer_orbit")
                || Equals(this.m_dialogOwnerTag, n"dc_act03_orbital_console")
                || Equals(this.m_dialogOwnerTag, n"dc_act03_elena")
                || Equals(this.m_dialogOwnerTag, n"dc_act03_seal_console")) {
            this.m_act03.ReopenDialogHub(this.m_dialogOwnerTag);
            return;
        }
        if IsDefined(this.m_act02)
            && (Equals(this.m_dialogOwnerTag, n"dc_act02_sable_ctrl") || Equals(this.m_dialogOwnerTag, n"dc_act02_console") || Equals(this.m_dialogOwnerTag, n"dc_act02_hex_wire")) {
            this.m_act02.ReopenDialogHub(this.m_dialogOwnerTag);
            return;
        }
        if IsDefined(this.m_act01) {
            this.m_act01.ReopenDialogHub(this.m_dialogOwnerTag);
        }
    }

    // --- Archivo Analógico CRT 1984 y Hub Previo de Kabuki (v0.4.0–v0.6.0) ---

    private final func FormatDocTwoDigits(docIndex: Int32) -> String {
        if docIndex < 10 {
            return "0" + IntToString(docIndex);
        }
        return IntToString(docIndex);
    }

    private final func GetArchiveShardPath(docIndex: Int32) -> String {
        switch docIndex {
            case 1:
                return "onscreens/dead_channel_shards/dc_shard_doc_01";
            case 2:
                return "onscreens/dead_channel_shards/dc_shard_doc_02";
            case 3:
                return "onscreens/dead_channel_shards/dc_shard_doc_03";
            case 4:
                return "onscreens/dead_channel_shards/dc_shard_doc_04";
            case 5:
                return "onscreens/dead_channel_shards/dc_shard_p0_ataud44";
            case 6:
                return "onscreens/dead_channel_shards/dc_shard_doc_06";
            case 7:
                return "onscreens/dead_channel_shards/dc_shard_doc_07";
            case 8:
                return "onscreens/dead_channel_shards/dc_shard_doc_08";
            case 9:
                return "onscreens/dead_channel_shards/dc_shard_a1_koga_report";
            case 10:
                return "onscreens/dead_channel_shards/dc_shard_a1_sensora_brief";
            case 11:
                return "onscreens/dead_channel_shards/dc_shard_doc_11";
            case 12:
                return "onscreens/dead_channel_shards/dc_shard_doc_12";
            case 13:
                return "onscreens/dead_channel_shards/dc_shard_doc_13";
            case 14:
                return "onscreens/dead_channel_shards/dc_shard_doc_14";
            case 15:
                return "onscreens/dead_channel_shards/dc_shard_doc_15";
            case 16:
                return "onscreens/dead_channel_shards/dc_shard_doc_16";
            case 17:
                return "onscreens/dead_channel_shards/dc_shard_doc_17";
            case 18:
                return "onscreens/dead_channel_shards/dc_shard_doc_18";
            case 19:
                return "onscreens/dead_channel_shards/dc_shard_doc_19";
            case 20:
                return "onscreens/dead_channel_shards/dc_shard_doc_20";
            case 21:
                return "onscreens/dead_channel_shards/dc_shard_doc_21";
            case 22:
                return "onscreens/dead_channel_shards/dc_shard_doc_22";
            default:
                return "";
        }
    }

    public final func IsArchiveDocUnlocked(docIndex: Int32) -> Bool {
        if docIndex >= 1 && docIndex <= 4 {
            return true;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.GetGameInstance());
        if !IsDefined(qs) {
            return false;
        }
        switch docIndex {
            case 5:
                return qs.GetFact(n"dc_p0_crt_read") > 0 || qs.GetFact(n"dc_act00_stage") >= 4 || qs.GetFact(n"dc_p0_done") > 0;
            case 6:
                return qs.GetFact(n"dc_act00_stage") >= 6 || qs.GetFact(n"dc_p0_done") > 0 || qs.GetFact(n"dc_act01_stage") >= 2;
            case 7:
                return qs.GetFact(n"dc_act01_stage") >= 5 || qs.GetFact(n"dc_act01_done") > 0;
            case 8:
                return qs.GetFact(n"dc_act01_stage") >= 6 || qs.GetFact(n"dc_act01_done") > 0;
            case 9:
                return qs.GetFact(n"dc_act01_stage") >= 7 || qs.GetFact(n"dc_act01_done") > 0;
            case 10:
                return qs.GetFact(n"dc_act01_stage") >= 8 || qs.GetFact(n"dc_act01_done") > 0;
            case 11:
                return qs.GetFact(n"dc_a2_simstim_active") > 0 || qs.GetFact(n"dc_act02_stage") >= 3 || qs.GetFact(n"dc_act02_done") > 0;
            case 12:
                return qs.GetFact(n"dc_a2_turret_down") > 0 || qs.GetFact(n"dc_act02_stage") >= 4 || qs.GetFact(n"dc_act02_done") > 0;
            case 13:
                return qs.GetFact(n"dc_a2_twist_known") > 0 || qs.GetFact(n"dc_act02_stage") >= 7 || qs.GetFact(n"dc_act02_done") > 0;
            case 14:
                return qs.GetFact(n"dc_act02_stage") >= 7 || qs.GetFact(n"dc_act02_done") > 0;
            case 15:
                return qs.GetFact(n"dc_act03_stage") >= 2 || qs.GetFact(n"dc_act03_done") > 0;
            case 16:
                return qs.GetFact(n"dc_a3_orbital_rom_done") > 0 || qs.GetFact(n"dc_act03_stage") >= 4 || qs.GetFact(n"dc_act03_done") > 0;
            case 17:
                return qs.GetFact(n"dc_act03_stage") >= 5 || qs.GetFact(n"dc_act03_done") > 0;
            case 18:
                return qs.GetFact(n"dc_a3_twist2_known") > 0 || qs.GetFact(n"dc_act03_stage") >= 8 || qs.GetFact(n"dc_act03_done") > 0;
            case 19:
                return qs.GetFact(n"dc_act04_stage") >= 2 || qs.GetFact(n"dc_act04_done") > 0;
            case 20:
                return qs.GetFact(n"dc_a4_clara_greeted") > 0 || qs.GetFact(n"dc_act04_stage") >= 5 || qs.GetFact(n"dc_act04_done") > 0;
            case 21:
                return qs.GetFact(n"dc_a4_mnemos_greeted") > 0 || qs.GetFact(n"dc_act04_stage") >= 6 || qs.GetFact(n"dc_act04_done") > 0;
            case 22:
                return qs.GetFact(n"dc_act04_done") > 0;
            default:
                return false;
        }
    }

    public final func GetArchiveDocData(
        docIndex: Int32,
        outFileLabel: script_ref<String>,
        outTitle: script_ref<String>,
        outMeta: script_ref<String>,
        outPage1: script_ref<String>,
        outPage2: script_ref<String>,
        outUnlocked: script_ref<Bool>
    ) -> Void {
        let two: String = this.FormatDocTwoDigits(docIndex);
        let prefix: String = "dc_doc_" + two;
        outUnlocked = this.IsArchiveDocUnlocked(docIndex);
        outFileLabel = this.GetLoc(StringToName(prefix + "_file"), two + " // ARCHIVO");
        outTitle = this.GetLoc(StringToName(prefix + "_title"), "EXPEDIENTE " + two);
        outMeta = this.GetLoc(StringToName(prefix + "_meta"), "NODO 1986-X // CINTA MAGNÉTICA");
        outPage1 = this.GetLoc(StringToName(prefix + "_p1"), "");
        outPage2 = this.GetLoc(StringToName(prefix + "_p2"), "");
    }

    public final func SyncUnlockedArchiveJournalEntries() -> Void {
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(this.GetGameInstance());
        if !IsDefined(jm) {
            return;
        }
        let i: Int32 = 1;
        while i <= 22 {
            if this.IsArchiveDocUnlocked(i) {
                let path: String = this.GetArchiveShardPath(i);
                if NotEquals(path, "") {
                    let entry: wref<JournalEntry> = jm.GetEntryByString(path, "gameJournalOnscreen");
                    if !IsDefined(entry) || NotEquals(jm.GetEntryState(entry), gameJournalEntryState.Active) {
                        jm.ChangeEntryState(path, "gameJournalOnscreen", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                    }
                }
            }
            i += 1;
        }
    }

    public final func OpenCrtArchiveTerminal(initialDocIndex: Int32, closeNarrEvent: CName, closeNarrFact: CName, closeNarrDur: Float) -> Void {
        if this.m_isCrtPopupOpen {
            return;
        }
        this.SyncUnlockedArchiveJournalEntries();
        this.HideWorldInteraction();
        this.HideDialogChoices();
        this.SetSkipSpeechHintVisible(false);
        if IsNameValid(closeNarrEvent) && NotEquals(closeNarrEvent, n"None") {
            this.InterruptAmbientFieldSpeech();
        }
        this.m_crtCloseNarrEvent = closeNarrEvent;
        this.m_crtCloseNarrFact = closeNarrFact;
        this.m_crtCloseNarrDur = closeNarrDur;
        this.m_isCrtPopupOpen = true;
        if this.m_isPlayingDialogueSequence && !this.m_pausedByUiMenu {
            this.OnUiMenuChanged(true);
        }

        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_hover");
        }

        let popup: ref<DeadChannelCrtArchivePopup> = new DeadChannelCrtArchivePopup();
        popup.Setup(this, initialDocIndex);
        GameInstance.GetUISystem(game).QueueEvent(ShowCustomPopupEvent.Create(popup));
    }

    public final func OnCrtArchiveClosed() -> Void {
        if !this.m_isCrtPopupOpen {
            return;
        }
        this.m_isCrtPopupOpen = false;
        let game: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        this.m_interactionGuardUntil = MaxF(this.m_interactionGuardUntil, nowSim + 0.55);
        if this.m_pausedByUiMenu && !this.IsInSystemOrPauseMenu() {
            this.OnUiMenuChanged(false);
        }

        let evtName: CName = this.m_crtCloseNarrEvent;
        let factName: CName = this.m_crtCloseNarrFact;
        let dur: Float = this.m_crtCloseNarrDur;
        this.m_crtCloseNarrEvent = n"None";
        this.m_crtCloseNarrFact = n"None";
        this.m_crtCloseNarrDur = 0.00;

        if IsNameValid(evtName) && NotEquals(evtName, n"None") && !this.m_isPlayingDialogueSequence {
            let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
            let shouldPlay: Bool = !IsNameValid(factName) || Equals(factName, n"None") || (IsDefined(qs) && qs.GetFact(factName) == 0);
            if shouldPlay {
                if IsDefined(qs) && IsNameValid(factName) && NotEquals(factName, n"None") {
                    qs.SetFact(factName, 1);
                }
                let steps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps, this.MakeSpeechStep(evtName, n"v_narr", n"V", scnDialogLineType.Regular, dur));
                this.StartSpeechSequence(steps, 0);
            }
        }
    }

    public final func ShowKabukiTerminalHub(isAct01: Bool, canResumeOrReplay: Bool) -> Void {
        this.m_kabukiHubIsAct01 = isAct01;
        this.m_kabukiHubCanResume = canResumeOrReplay;
        this.SyncUnlockedArchiveJournalEntries();

        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.GetGameInstance());
        let a1Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act01_done") > 0;
        let a2Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act02_done") > 0;
        let a3Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act03_done") > 0;
        let a4Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act04_done") > 0;

        let choices: array<ListChoiceData>;
        let optionIds: array<Int32>;

        ArrayPush(choices, this.MakeDialogChoice(this.GetLoc(n"dc_kabuki_hub_read_crt", "Leer Archivo Analógico 1986-X (Contexto 1984 y Expedientes)"), false, false));
        ArrayPush(optionIds, 1);

        if a3Done && IsDefined(this.m_act04) {
            let act4Label: String = a4Done
                ? this.GetLoc(n"dc_kabuki_hub_act4_replay", "[ACTO IV] Rejugar Final — La Rejilla Profunda y la Orilla de Ceniza")
                : this.GetLoc(n"dc_kabuki_hub_act4_start", "[ACTO IV] La Rejilla Profunda y la Orilla de Ceniza — Conectar cinta 4 (Final)");
            ArrayPush(choices, this.MakeDialogChoice(act4Label, !a4Done, false));
            ArrayPush(optionIds, 6);
        }

        if a2Done && IsDefined(this.m_act03) {
            let act3Label: String = a3Done
                ? this.GetLoc(n"dc_kabuki_hub_act3_replay", "[ACTO III] Rejugar Aguja Solsticio y Villa Marfil (1984)")
                : this.GetLoc(n"dc_kabuki_hub_act3_start", "[ACTO III] La Aguja Solsticio y Villa Marfil — Conectar cinta 3");
            ArrayPush(choices, this.MakeDialogChoice(act3Label, !a3Done, false));
            ArrayPush(optionIds, 5);
        }

        if a1Done && IsDefined(this.m_act02) {
            let act2Label: String = a2Done
                ? this.GetLoc(n"dc_kabuki_hub_act2_replay", "[ACTO II] Rejugar «La Pirámide Sensora»")
                : this.GetLoc(n"dc_kabuki_hub_act2_start", "[ACTO II] La Pirámide Sensora — Conectar cinta 2");
            ArrayPush(choices, this.MakeDialogChoice(act2Label, !a2Done, false));
            ArrayPush(optionIds, 4);

            ArrayPush(choices, this.MakeDialogChoice(this.GetLoc(n"dc_kabuki_hub_act1_replay", "[ACTO I] Rebobinar y rejugar Dársena Gris y La Clínica"), false, false));
            ArrayPush(optionIds, 2);
        } else {
            let enterLabel: String = canResumeOrReplay
                ? this.GetLoc(n"dc_kabuki_hub_jack_in_resume", "Reanudar enlace en Dársena Gris (1984)")
                : this.GetLoc(n"dc_kabuki_hub_jack_in_start", "Conectar cinta magnética — Entrar en Dársena Gris (1984)");
            ArrayPush(choices, this.MakeDialogChoice(enterLabel, true, false));
            ArrayPush(optionIds, 2);
        }

        ArrayPush(choices, this.MakeDialogChoice(this.GetLoc(n"dc_kabuki_hub_leave", "Apartarse del sarcófago"), false, false));
        ArrayPush(optionIds, 3);

        this.PushDialogHub(n"dc_kabuki_terminal", this.GetLoc(n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X"), choices, optionIds);
    }

    public final func HandleKabukiTerminalChoice(optionId: Int32) -> Bool {
        let game: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let a1Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act01_done") > 0;
        let a2Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act02_done") > 0;
        let a3Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act03_done") > 0;
        if optionId == 1 {
            this.OpenCrtArchiveTerminal(a3Done ? 19 : (a2Done ? 15 : (a1Done ? 11 : 1)), n"None", n"None", 0.00);
            return true;
        }
        if optionId == 6 {
            let player4: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
            if IsDefined(this.m_act04) {
                return this.m_act04.ExecuteKabukiJackIn(player4);
            }
            return false;
        }
        if optionId == 5 {
            let player3: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
            if IsDefined(this.m_act03) {
                return this.m_act03.ExecuteKabukiJackIn(player3);
            }
            return false;
        }
        if optionId == 4 {
            let player2: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
            if IsDefined(this.m_act02) {
                return this.m_act02.ExecuteKabukiJackIn(player2);
            }
            return false;
        }
        if optionId == 2 {
            let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
            if (a1Done || this.m_kabukiHubIsAct01) && IsDefined(this.m_act01) {
                return this.m_act01.ExecuteKabukiJackIn(player);
            }
            if IsDefined(this.m_act00) {
                return this.m_act00.ExecuteKabukiJackIn(player);
            }
            return false;
        }
        if optionId == 3 {
            this.m_interactionGuardUntil = nowSim + 0.55;
            return true;
        }
        return false;
    }

    private final func EnsureActiveDialogHubVisible() -> Void {
        if !this.m_dialogActive || this.m_pausedByUiMenu || this.IsUiBlockingWorldInput() {
            return;
        }
        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
        if !IsDefined(uiBB) {
            return;
        }
        let hubDef: ref<UIInteractionsDef> = GetAllBlackboardDefs().UIInteractions;
        let existing: DialogChoiceHubs = FromVariant<DialogChoiceHubs>(uiBB.GetVariant(hubDef.DialogChoiceHubs));
        if this.IsExternalDialogHubBlocking(existing, uiBB, hubDef) {
            return;
        }
        let curHubId: Int32 = this.m_dialogHubSeqId;
        let hasOurHub: Bool = ArraySize(existing.choiceHubs) > 0 && existing.choiceHubs[0].id == curHubId;
        let activeOk: Bool = uiBB.GetInt(hubDef.ActiveChoiceHubID) == curHubId;
        let visuallyOk: Bool = !IsDefined(this.m_dialogWidgetCtrl) || this.m_dialogWidgetCtrl.DcIsVisuallyOpen();
        if hasOurHub && activeOk && visuallyOk {
            return;
        }
        if ArraySize(this.m_cachedDialogHubs.choiceHubs) > 0 && IsDefined(this.m_dialogWidgetCtrl) {
            if !hasOurHub || !activeOk {
                let visInfo: VisualizersInfo;
                visInfo.activeVisId = curHubId;
                ArrayPush(visInfo.visIds, curHubId);
                uiBB.SetVariant(hubDef.DialogChoiceHubs, ToVariant(this.m_cachedDialogHubs), false);
                uiBB.SetInt(hubDef.ActiveChoiceHubID, curHubId, false);
                uiBB.SetInt(hubDef.SelectedIndex, this.m_dialogSelectedIdx, false);
                uiBB.SetVariant(hubDef.VisualizersInfo, ToVariant(visInfo), false);
            }
            if !visuallyOk {
                this.m_dialogWidgetCtrl.DcSyncAndReveal(ToVariant(this.m_cachedDialogHubs), curHubId, this.m_dialogSelectedIdx);
            } else {
                this.m_dialogWidgetCtrl.DcEnsureVisible();
            }
            return;
        }
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        if (nowSim - this.m_lastDialogReopenAt) >= 0.75 {
            this.m_lastDialogReopenAt = nowSim;
            this.ReopenActiveDialogHub();
        }
    }

    public final func OnDialogConfirmPressed() -> Void {
        if !this.m_dialogActive {
            return;
        }
        if IsDefined(this.m_dialogWidgetCtrl) && !this.m_dialogWidgetCtrl.DcIsVisuallyOpen() {
            if ArraySize(this.m_cachedDialogHubs.choiceHubs) > 0 {
                this.m_dialogWidgetCtrl.DcSyncAndReveal(ToVariant(this.m_cachedDialogHubs), this.m_dialogHubSeqId, this.m_dialogSelectedIdx);
            } else {
                this.m_dialogWidgetCtrl.DcEnsureVisible();
            }
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        if now - this.m_dialogOpenedAt >= 0.16 {
            this.m_dialogConfirmArmed = true;
        }
    }

    public final func ConfirmSelectedDialogChoice() -> Bool {
        if !this.m_dialogActive || this.m_dialogSelectedIdx < 0 || this.m_dialogSelectedIdx >= ArraySize(this.m_dialogOptionIds) {
            return false;
        }
        let game: GameInstance = this.GetGameInstance();
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if !this.m_dialogConfirmArmed || (now - this.m_dialogOpenedAt) < 0.16 {
            return true;
        }
        this.m_dialogConfirmArmed = false;
        this.m_speechSkipBlockedUntil = now + 0.55;
        let ownerTag: CName = this.m_dialogOwnerTag;
        let optionId: Int32 = this.m_dialogOptionIds[this.m_dialogSelectedIdx];
        this.HideDialogChoices();
        this.StopCurrentSpeechAudio();
        if IsDefined(this.m_act00) && Equals(ownerTag, n"dc_act00_payphone") {
            return this.m_act00.HandleDialogOption(optionId);
        }
        if Equals(ownerTag, n"dc_kabuki_terminal") {
            return this.HandleKabukiTerminalChoice(optionId);
        }
        if IsDefined(this.m_act04)
            && (Equals(ownerTag, n"dc_act04_rime_wall")
                || Equals(ownerTag, n"dc_act04_clara")
                || Equals(ownerTag, n"dc_act04_mnemos")
                || Equals(ownerTag, n"dc_act04_core_switch")) {
            return this.m_act04.HandleDialogOption(ownerTag, optionId);
        }
        if IsDefined(this.m_act03)
            && (Equals(ownerTag, n"dc_act03_mercer_orbit")
                || Equals(ownerTag, n"dc_act03_orbital_console")
                || Equals(ownerTag, n"dc_act03_elena")
                || Equals(ownerTag, n"dc_act03_seal_console")) {
            return this.m_act03.HandleDialogOption(ownerTag, optionId);
        }
        if IsDefined(this.m_act02)
            && (Equals(ownerTag, n"dc_act02_sable_ctrl") || Equals(ownerTag, n"dc_act02_console") || Equals(ownerTag, n"dc_act02_hex_wire")) {
            return this.m_act02.HandleDialogOption(ownerTag, optionId);
        }
        if IsDefined(this.m_act01) {
            return this.m_act01.HandleDialogOption(ownerTag, optionId);
        }
        return false;
    }

    public final func ShowWorldInteraction(kind: Int32, titleKey: CName, titleFallback: String, actionKey: CName, actionFallback: String, isTalkIcon: Bool) -> Void {
        if this.IsInteractionGuardActive() {
            this.HideWorldInteraction();
            return;
        }
        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
        if !IsDefined(uiBB) {
            return;
        }
        let hubDef: ref<UIInteractionsDef> = GetAllBlackboardDefs().UIInteractions;
        let existing: InteractionChoiceHubData = FromVariant<InteractionChoiceHubData>(uiBB.GetVariant(hubDef.InteractionChoiceHub));
        if !this.IsOffGridActive() && existing.active && !this.IsOurInteractionHubId(existing.id) {
            this.m_interactionShown = false;
            return;
        }
        if this.m_interactionShown && existing.active && this.IsOurInteractionHubId(existing.id) && this.m_interactionKind == kind {
            return;
        }

        let choice: InteractionChoiceData;
        choice.inputAction = n"Choice1";
        choice.rawInputKey = EInputKey.IK_F;
        choice.isHoldAction = false;
        choice.localizedName = this.GetLoc(actionKey, actionFallback);
        ChoiceTypeWrapper.SetType(choice.type, gameinteractionsChoiceType.QuestImportant);
        let iconRecord: wref<ChoiceCaptionIconPart_Record>;
        if isTalkIcon {
            iconRecord = TweakDBInterface.GetChoiceCaptionIconPartRecord(t"ChoiceCaptionParts.TalkIcon");
        }
        if !IsDefined(iconRecord) {
            iconRecord = TweakDBInterface.GetChoiceCaptionIconPartRecord(t"ChoiceCaptionParts.UseIcon");
        }
        if IsDefined(iconRecord) {
            InteractionChoiceCaption.AddPartFromRecord(choice.captionParts, iconRecord);
        }

        let data: InteractionChoiceHubData;
        data.id = -895501;
        data.active = true;
        data.flags = EVisualizerDefinitionFlags.None;
        data.title = this.GetLoc(titleKey, titleFallback);
        ArrayPush(data.choices, choice);

        let visInfo: VisualizersInfo;
        visInfo.activeVisId = -895501;
        ArrayPush(visInfo.visIds, -895501);

        uiBB.SetVariant(hubDef.InteractionChoiceHub, ToVariant(data), true);
        uiBB.SetVariant(hubDef.VisualizersInfo, ToVariant(visInfo), true);
        this.m_interactionShown = true;
        this.m_interactionKind = kind;
    }

    public final func HideWorldInteraction() -> Void {
        if !this.m_interactionShown {
            return;
        }
        this.m_interactionShown = false;
        this.m_interactionKind = 0;
        let uiBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
        if !IsDefined(uiBB) {
            return;
        }
        let hubDef: ref<UIInteractionsDef> = GetAllBlackboardDefs().UIInteractions;
        let existing: InteractionChoiceHubData = FromVariant<InteractionChoiceHubData>(uiBB.GetVariant(hubDef.InteractionChoiceHub));
        if this.IsOurInteractionHubId(existing.id) {
            let empty: InteractionChoiceHubData;
            empty.id = -895501;
            empty.active = false;
            let visInfo: VisualizersInfo;
            visInfo.activeVisId = -1;
            uiBB.SetVariant(hubDef.InteractionChoiceHub, ToVariant(empty), true);
            uiBB.SetVariant(hubDef.VisualizersInfo, ToVariant(visInfo), true);
        }
    }

    public final func TryHandleWorldInteractionInput() -> Bool {
        if !this.m_interactionShown || this.m_interactionKind <= 0 || this.IsSpeechBlockingWorldInteraction() || this.IsUiBlockingWorldInput() || this.IsInteractionGuardActive() {
            return false;
        }
        let kind: Int32 = this.m_interactionKind;
        this.HideWorldInteraction();
        this.InterruptAmbientFieldSpeech();
        let handled: Bool = false;
        if kind >= 400 && IsDefined(this.m_act04) {
            handled = this.m_act04.HandleInteraction(kind);
        } else if kind >= 300 && IsDefined(this.m_act03) {
            handled = this.m_act03.HandleInteraction(kind);
        } else if kind >= 200 && IsDefined(this.m_act02) {
            handled = this.m_act02.HandleInteraction(kind);
        } else if kind >= 100 && IsDefined(this.m_act01) {
            handled = this.m_act01.HandleInteraction(kind);
        } else if IsDefined(this.m_act00) {
            handled = this.m_act00.HandleInteraction(kind);
        }
        if handled {
            FTLog("[DeadChannel][Interact] Handled kind=" + IntToString(kind));
        }
        return handled;
    }

    // --- Controles CET de Estudio (Fase 0 y Acto I) ---

    public final func TeleportToKabukiBridge() -> Void {
        this.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, 0);
    }

    public final func TeleportToGreyDock() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_p0_done") == 0 && qs.GetFact(n"dc_act00_stage") < 2 {
            qs.SetFact(n"dc_act00_stage", 2);
            if IsDefined(this.m_act00) {
                this.m_act00.ActivateObjectiveStage(2, true);
            }
        }
        this.PrewarmAndTeleport(new Vector4(-1120.00, 1732.00, 680.35, 1.00), 0.00, 1, 0);
    }

    public final func TeleportToCoffin44() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_p0_done") == 0 && qs.GetFact(n"dc_act00_stage") < 3 {
            qs.SetFact(n"dc_act00_stage", 3);
            if IsDefined(this.m_act00) {
                this.m_act00.ActivateObjectiveStage(3, true);
            }
        }
        this.PrewarmAndTeleport(new Vector4(-1120.00, 1790.20, 680.35, 1.00), 0.00, 1, 0);
    }

    public final func TeleportToGridTestRoom() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_p0_done") == 0 && qs.GetFact(n"dc_act00_stage") < 5 {
            qs.SetFact(n"dc_act00_stage", 5);
            if IsDefined(this.m_act00) {
                this.m_act00.ActivateObjectiveStage(5, true);
            }
        }
        this.PrewarmAndTeleport(new Vector4(-1120.00, 1920.00, -319.65, 1.00), 0.00, 2, 102);
    }

    public final func StartOrJumpAct1() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            if qs.GetFact(n"dc_act01_stage") < 2 {
                qs.SetFact(n"dc_act01_stage", 2);
                if IsDefined(this.m_act01) {
                    this.m_act01.ActivateObjectiveStage(2, true);
                }
            }
        }
        this.PrewarmAndTeleport(new Vector4(-1120.00, 1736.50, 680.35, 1.00), 0.00, 1, 201);
    }

    public final func TeleportToBrokenBeacon() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_p0_done") == 0 {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
        }
        if IsDefined(qs) && qs.GetFact(n"dc_act01_stage") < 3 {
            qs.SetFact(n"dc_act01_stage", 3);
            if IsDefined(this.m_act01) {
                this.m_act01.ActivateObjectiveStage(3, true);
            }
        }
        this.SetBrokenBeaconVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(1620.00, -800.20, 53.90, 1.00), -90.00, 3, 203);
    }

    public final func TeleportToBackAlley() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_p0_done") == 0 {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
        }
        if IsDefined(qs) && qs.GetFact(n"dc_act01_stage") < 5 {
            qs.SetFact(n"dc_act01_stage", 5);
            if IsDefined(this.m_act01) {
                this.m_act01.ActivateObjectiveStage(5, true);
            }
        }
        this.PrewarmAndTeleport(new Vector4(-1671.50, 2383.20, 18.40, 1.00), 58.00, 4, 204);
    }

    public final func TeleportToNerveClinic() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_p0_done") == 0 {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
        }
        if IsDefined(qs) && qs.GetFact(n"dc_act01_stage") < 6 {
            qs.SetFact(n"dc_act01_stage", 6);
            if IsDefined(this.m_act01) {
                this.m_act01.ActivateObjectiveStage(6, true);
            }
        }
        this.SetClinicVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(-1686.00, 2386.10, 18.42, 1.00), -148.90, 5, 205);
    }

    public final func TeleportToMercerSafehouse() -> Void {
        this.m_labForceBar = false;
        this.m_labForceClinic = false;
        this.SetBrokenBeaconVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(1661.91, -787.40, 49.88, 1.00), -165.00, 6, 207);
    }

    public final func TeleportFromMercerToClinic() -> Void {
        this.m_labForceBar = false;
        this.m_labForceClinic = false;
        this.SetClinicVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(-1682.55, 2382.70, 18.38, 1.00), 121.10, 5, 0);
    }

    // --- Laboratorio CET: NPCs Únicos, Workspots y Silla Quirúrgica (v0.3.6) ---

    public final func LabTeleportToBar() -> String {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            return "Lab Bar: Jugador no listo.";
        }
        this.StandPlayerUpFromSurgicalChair();
        this.m_labForceBar = true;
        this.m_labForceClinic = false;
        this.ResetWorkspotTracking();
        this.SetBrokenBeaconVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(1633.50, -797.00, 53.90, 1.00), -90.00, 3, 0);
        if IsDefined(this.m_act01) {
            this.m_act01.EnsureBarPropsAndActors(player);
        }
        this.ScheduleTick(0.15);
        return "Lab Bar: Teletransportado a El Faro Roto (Vasko + Sable).";
    }

    public final func LabTeleportToClinic() -> String {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            return "Lab Clinica: Jugador no listo.";
        }
        this.StandPlayerUpFromSurgicalChair();
        this.m_labForceBar = false;
        this.m_labForceClinic = true;
        this.ResetWorkspotTracking();
        this.SetClinicVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(-1685.50, 2385.20, 18.40, 1.00), -170.00, 5, 0);
        if IsDefined(this.m_act01) {
            this.m_act01.EnsureClinicPropsAndActors(player);
        }
        this.ScheduleTick(0.15);
        return "Lab Clinica: Teletransportado al quirofano de Koga (Solo Koga + Silla).";
    }

    public final func LabTeleportToMercerRoom() -> String {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            return "Lab Sala Mercer: Jugador no listo.";
        }
        this.StandPlayerUpFromSurgicalChair();
        this.m_labForceBar = false;
        this.m_labForceClinic = false;
        this.ResetWorkspotTracking();
        this.SetBrokenBeaconVanillaSuppressed(true);
        this.PrewarmAndTeleport(new Vector4(1661.91, -787.40, 49.88, 1.00), -165.00, 6, 0);
        if IsDefined(this.m_act01) {
            this.m_act01.EnsureMercerRoomActors(player);
        }
        this.ScheduleTick(0.15);
        return "Lab Sala Mercer: Teletransportado a la sala privada (Mercer + Sable).";
    }

    public final func LabTogglePlayerChair() -> String {
        if !IsDefined(this.m_act01) {
            return "Lab Silla: Handler Acto I no listo.";
        }
        if this.IsPlayerInSurgicalChair() {
            this.StandPlayerUpFromSurgicalChair();
            return "Lab Silla: V levantada/o de la silla quirurgica.";
        }
        this.m_labForceBar = false;
        this.m_labForceClinic = true;
        this.SitPlayerInSurgicalChair(this.m_act01.GetSurgicalChairPos(), this.m_act01.GetSurgicalChairYaw());
        this.ScheduleTick(0.15);
        return "Lab Silla: Montando a V en silla quirurgica (-1685.58, 2382.49).";
    }

    public final func LabRemountWorkspots() -> String {
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !IsDefined(this.m_act01) {
            return "Lab Workspots: Sesion no lista.";
        }
        this.StopNpcWorkspotById(this.m_act01.GetVaskoId());
        this.StopNpcWorkspotById(this.m_act01.GetSableBarId());
        this.StopNpcWorkspotById(this.m_act01.GetSableClinicId());
        this.StopNpcWorkspotById(this.m_act01.GetKogaId());
        this.StopNpcWorkspotById(this.m_act01.GetMercerId());
        this.ResetWorkspotTracking();
        let loc: Int32 = IsDefined(this.m_worldLock) ? this.m_worldLock.GetLocation() : 0;
        if this.m_labForceBar || loc == 3 {
            this.m_act01.EnsureBarPropsAndActors(player);
        }
        if this.m_labForceClinic || loc == 5 || loc == 4 {
            this.m_act01.EnsureClinicPropsAndActors(player);
        }
        if loc == 6 {
            this.m_act01.EnsureMercerRoomActors(player);
        }
        this.ScheduleTick(0.15);
        return "Lab Workspots: Reiniciados y re-anclados.";
    }

    private final func FormatNpcWorkspotDiag(label: String, npcId: EntityID, slotTag: CName, des: ref<DynamicEntitySystem>, ws: ref<WorkspotGameSystem>) -> String {
        let slot: Int32 = this.GetWorkspotSlotIdx(slotTag);
        let tries: Int32 = slot >= 0 ? this.m_wsAttempts[slot] : 0;
        let tier: Int32 = slot >= 0 ? this.m_wsLastTier[slot] : 0;
        if !EntityID.IsDefined(npcId) || !IsDefined(des) || !des.IsSpawned(npcId) {
            return label + ": no-spawned (tries=" + ToString(tries) + ")";
        }
        let npc: ref<NPCPuppet> = des.GetEntity(npcId) as NPCPuppet;
        if !IsDefined(npc) {
            return label + ": no-puppet";
        }
        let appName: String = NameToString(npc.GetCurrentAppearanceName());
        let inWs: Bool = IsDefined(ws) && ws.IsActorInWorkspot(npc);
        let animStr: String = "-";
        if inWs && IsDefined(ws) {
            let inst: ref<workWorkspotInstance> = ws.GetWorkspotInstance(npcId);
            if IsDefined(inst) {
                animStr = NameToString(inst.animName);
                if Equals(animStr, "") || Equals(animStr, "None") {
                    animStr = NameToString(inst.idleAnim);
                }
            }
        }
        return label + ": app=" + appName + " | inWS=" + ToString(inWs) + " | tier=" + ToString(tier) + "/" + ToString(tries) + " | anim=" + animStr;
    }

    public final func LabGetStatusText() -> String {
        if !IsDefined(this.m_act01) {
            return "Lab no inicializado.";
        }
        let game: GameInstance = this.GetGameInstance();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        let ws: ref<WorkspotGameSystem> = GameInstance.GetWorkspotSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let chairStatus: String = "Silla V: out";
        if IsDefined(player) && IsDefined(ws) && ws.IsActorInWorkspot(player) {
            let pAnim: String = "-";
            let pInst: ref<workWorkspotInstance> = ws.GetWorkspotInstance(player.GetEntityID());
            if IsDefined(pInst) {
                pAnim = NameToString(pInst.animName);
                if Equals(pAnim, "") || Equals(pAnim, "None") {
                    pAnim = NameToString(pInst.idleAnim);
                }
            }
            chairStatus = "Silla V: inWS=true (tries=" + ToString(this.m_playerChairMountTries) + ") | anim=" + pAnim;
        } else if this.m_playerInSurgicalChair {
            chairStatus = "Silla V: mounting (tries=" + ToString(this.m_playerChairMountTries) + ")";
        }
        return this.FormatNpcWorkspotDiag("Vasko", this.m_act01.GetVaskoId(), n"vasko", des, ws)
            + "\n" + this.FormatNpcWorkspotDiag("Sable", this.m_act01.GetSableBarId(), n"sable", des, ws)
            + "\n" + this.FormatNpcWorkspotDiag("DrKoga", this.m_act01.GetKogaId(), n"koga", des, ws)
            + "\n" + this.FormatNpcWorkspotDiag("Mercer", this.m_act01.GetMercerId(), n"mercer", des, ws)
            + "\n" + chairStatus;
    }

    public final func StartOrJumpAct2() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
        }
        if IsDefined(this.m_act02) && IsDefined(player) {
            this.m_act02.ExecuteKabukiJackIn(player);
        }
    }

    public final func TeleportToSensoraControl() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            if qs.GetFact(n"dc_act02_stage") < 2 {
                qs.SetFact(n"dc_act02_stage", 2);
                if IsDefined(this.m_act02) {
                    this.m_act02.ActivateObjectiveStage(2, true);
                }
            }
        }
        if IsDefined(this.m_act02) {
            this.PrewarmAndTeleport(this.m_act02.GetCtrlSpawnPos(), this.m_act02.GetCtrlSpawnYaw(), 7, 301);
        }
    }

    public final func TeleportToSensoraHall() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_a2_turret_down", 1);
            if qs.GetFact(n"dc_act02_stage") < 5 {
                qs.SetFact(n"dc_act02_stage", 5);
                if IsDefined(this.m_act02) {
                    this.m_act02.ActivateObjectiveStage(5, true);
                }
            }
        }
        if IsDefined(this.m_act02) {
            this.PrewarmAndTeleport(this.m_act02.GetHallSpawnPos(), this.m_act02.GetHallSpawnYaw(), 8, 302);
        }
    }

    public final func TeleportToSensoraVault() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_a2_turret_down", 1);
            if qs.GetFact(n"dc_act02_stage") < 6 {
                qs.SetFact(n"dc_act02_stage", 6);
                if IsDefined(this.m_act02) {
                    this.m_act02.ActivateObjectiveStage(6, true);
                }
            }
        }
        if IsDefined(this.m_act02) {
            this.PrewarmAndTeleport(this.m_act02.GetVaultSpawnPos(), this.m_act02.GetVaultSpawnYaw(), 9, 303);
        }
    }

    public final func ToggleSimStimHudLab() -> Void {
        this.m_labForceSimStim = !this.m_labForceSimStim;
        if this.m_labForceSimStim {
            this.SetSimStimHudState(
                true,
                n"sable",
                "SIMSTIM // SABLE-04",
                "[LAB 440x440]",
                this.GetLoc(n"dc_simstim_ready", "Enlace SimStim activo"),
                this.GetLoc(n"dc_sim_lab_detail", "PRUEBA DE TELEMETRÍA MONOCROMA EN VIVO"),
                this.GetLoc(n"dc_sim_142_nowifi", "14.2 MHz COAXIAL // SIN WI-FI"),
                false
            );
        } else {
            this.HideSimStimHud();
        }
    }

    public final func ResetAct2() -> Void {
        this.m_speechToken += 1;
        this.m_teleportToken += 1;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;
        this.m_labForceSimStim = false;

        this.StopCurrentSpeechAudio();
        this.SetSkipSpeechHintVisible(false);
        this.HideDialogChoices();
        this.HideWorldInteraction();
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.ClearMappin();
        this.HideSimStimHud();
        this.CleanupAllIsolatedShells();
        this.SyncAudiowareEngineState(true);

        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(this.m_worldLock) {
            this.m_worldLock.SetOffGridState(player, false, 0);
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
            this.m_act04.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act03) {
            this.m_act03.CleanupEntities();
            this.m_act03.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act02) {
            this.m_act02.CleanupEntities();
            this.m_act02.ResetJournalAndFacts();
        }
        if IsDefined(qs) {
            qs.SetFact(n"dc_act04_rewarded", 0);
            qs.SetFact(n"dc_act03_rewarded", 0);
            qs.SetFact(n"dc_act02_rewarded", 0);
        }
        this.m_sessionReadyTicks = 12;
        this.ScheduleTick(0.40);
    }

    public final func StartOrJumpAct3() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);
        }
        if IsDefined(this.m_act03) && IsDefined(player) {
            this.m_act03.ExecuteKabukiJackIn(player);
        }
    }

    public final func TeleportToOrbitalSpire() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);
            if qs.GetFact(n"dc_act03_stage") < 2 {
                qs.SetFact(n"dc_act03_stage", 2);
                if IsDefined(this.m_act03) {
                    this.m_act03.ActivateObjectiveStage(2, true);
                }
            }
        }
        if IsDefined(this.m_act03) && IsDefined(player) {
            this.m_act03.EnterOrbitalSpireSafely(player, 2, 401);
        }
    }

    public final func TeleportToVillaMarfil() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);
            qs.SetFact(n"dc_a3_hatch_open", 1);
            qs.SetFact(n"dc_a3_orbital_rom_done", 1);
            if qs.GetFact(n"dc_act03_stage") < 5 {
                qs.SetFact(n"dc_act03_stage", 5);
                if IsDefined(this.m_act03) {
                    this.m_act03.ActivateObjectiveStage(5, true);
                }
            }
        }
        if IsDefined(this.m_act03) {
            this.SetVillaMarfilLightingActive(true);
            this.PrewarmAndTeleport(this.m_act03.GetVillaSpawnPos(), this.m_act03.GetVillaSpawnYaw(), 11, 402);
        }
    }

    public final func ResetAct3() -> Void {
        this.m_speechToken += 1;
        this.m_teleportToken += 1;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;
        this.m_labForceSimStim = false;

        this.StopCurrentSpeechAudio();
        this.SetSkipSpeechHintVisible(false);
        this.HideDialogChoices();
        this.HideWorldInteraction();
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.ClearMappin();
        this.HideSimStimHud();
        this.CleanupAllIsolatedShells();
        this.SyncAudiowareEngineState(true);

        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(this.m_worldLock) {
            this.m_worldLock.SetOffGridState(player, false, 0);
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
            this.m_act04.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act03) {
            this.m_act03.CleanupEntities();
            this.m_act03.ResetJournalAndFacts();
        }
        if IsDefined(qs) {
            qs.SetFact(n"dc_act04_rewarded", 0);
            qs.SetFact(n"dc_act03_rewarded", 0);
        }
        this.m_sessionReadyTicks = 12;
        this.ScheduleTick(0.40);
    }

    public final func StartOrJumpAct4() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);
            qs.SetFact(n"dc_act03_done", 1);
            qs.SetFact(n"dc_act03_stage", 9);
        }
        if IsDefined(this.m_act04) && IsDefined(player) {
            this.m_act04.ExecuteKabukiJackIn(player);
        }
    }

    public final func TeleportToDeepGrid() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);
            qs.SetFact(n"dc_act03_done", 1);
            qs.SetFact(n"dc_act03_stage", 9);
            if qs.GetFact(n"dc_act04_stage") < 2 {
                qs.SetFact(n"dc_act04_stage", 2);
                if IsDefined(this.m_act04) {
                    this.m_act04.ActivateObjectiveStage(2, true);
                }
            }
        }
        if IsDefined(this.m_act04) {
            this.PrewarmAndTeleport(this.m_act04.GetDeepGridSpawnPos(), this.m_act04.GetDeepGridSpawnYaw(), 12, 501);
        }
    }

    public final func TeleportToAshShore() -> Void {
        let game: GameInstance = this.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_done", 1);
            qs.SetFact(n"dc_act00_stage", 7);
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);
            qs.SetFact(n"dc_act03_done", 1);
            qs.SetFact(n"dc_act03_stage", 9);
            qs.SetFact(n"dc_a4_ice1_down", 1);
            qs.SetFact(n"dc_a4_turrets_down", 1);
            qs.SetFact(n"dc_a4_ice2_down", 1);
            qs.SetFact(n"dc_a4_ice3_down", 1);
            if qs.GetFact(n"dc_act04_stage") < 5 {
                qs.SetFact(n"dc_act04_stage", 5);
                if IsDefined(this.m_act04) {
                    this.m_act04.ActivateObjectiveStage(5, true);
                }
            }
        }
        if IsDefined(this.m_act04) {
            this.PrewarmAndTeleport(this.m_act04.GetShoreSpawnPos(), this.m_act04.GetShoreSpawnYaw(), 13, 502);
        }
    }

    public final func ResetAct4() -> Void {
        this.m_speechToken += 1;
        this.m_teleportToken += 1;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;
        this.m_labForceSimStim = false;

        this.StopCurrentSpeechAudio();
        this.SetSkipSpeechHintVisible(false);
        this.HideDialogChoices();
        this.HideWorldInteraction();
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.ClearMappin();
        this.HideSimStimHud();
        this.CleanupAllIsolatedShells();
        this.SyncAudiowareEngineState(true);

        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(this.m_worldLock) {
            this.m_worldLock.SetOffGridState(player, false, 0);
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
            this.m_act04.ResetJournalAndFacts();
        }
        if IsDefined(qs) {
            qs.SetFact(n"dc_act04_rewarded", 0);
        }
        this.m_sessionReadyTicks = 12;
        this.ScheduleTick(0.40);
    }

    public final func ResetAct1() -> Void {
        this.m_speechToken += 1;
        this.m_teleportToken += 1;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;

        this.StopCurrentSpeechAudio();
        this.SetSkipSpeechHintVisible(false);
        this.HideDialogChoices();
        this.HideWorldInteraction();
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.ClearMappin();
        this.CleanupAllIsolatedShells();
        this.SyncAudiowareEngineState(true);

        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(this.m_worldLock) {
            this.m_worldLock.SetOffGridState(player, false, 0);
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
            this.m_act04.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act03) {
            this.m_act03.CleanupEntities();
            this.m_act03.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act02) {
            this.m_act02.CleanupEntities();
            this.m_act02.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act01) {
            this.m_act01.CleanupEntities();
            this.m_act01.ResetJournalAndFacts();
        }
        if IsDefined(qs) {
            qs.SetFact(n"dc_act04_rewarded", 0);
            qs.SetFact(n"dc_act03_rewarded", 0);
            qs.SetFact(n"dc_act02_rewarded", 0);
        }
        this.m_sessionReadyTicks = 12;
        this.ScheduleTick(0.40);
    }

    public final func ResetPhase0() -> Void {
        this.m_speechToken += 1;
        this.m_teleportToken += 1;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.m_journalPinSyncedTag = -1;
        this.m_journalPinSyncedPath = "";
        this.m_journalPinRetryTicks = 0;

        this.StopCurrentSpeechAudio();
        this.SetSkipSpeechHintVisible(false);
        this.HideDialogChoices();
        this.HideWorldInteraction();
        this.m_interactionGuardUntil = 0.00;
        this.m_isRegisteringMappin = false;
        this.ClearMappin();
        this.CleanupAllIsolatedShells();
        this.SyncAudiowareEngineState(true);

        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(this.m_worldLock) {
            this.m_worldLock.SetOffGridState(player, false, 0);
        }
        if IsDefined(this.m_act04) {
            this.m_act04.CleanupEntities();
            this.m_act04.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act03) {
            this.m_act03.CleanupEntities();
            this.m_act03.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act02) {
            this.m_act02.CleanupEntities();
            this.m_act02.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act01) {
            this.m_act01.CleanupEntities();
            this.m_act01.ResetJournalAndFacts();
        }
        if IsDefined(this.m_act00) {
            this.m_act00.CleanupEntities();
            this.m_act00.ResetJournalAndFacts();
        }
        if IsDefined(qs) {
            qs.SetFact(n"dc_act04_rewarded", 0);
            qs.SetFact(n"dc_act03_rewarded", 0);
            qs.SetFact(n"dc_act02_rewarded", 0);
        }
        this.m_sessionReadyTicks = 12;
        this.ScheduleTick(0.40);
    }

    // --- Bucle Principal ---

    public final func OnTick() -> Void {
        this.m_tickScheduled = false;
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;

        if !this.IsSessionActive(player) {
            this.m_sessionReadyTicks = 0;
            this.SetSkipSpeechHintVisible(false);
            this.HideDialogChoices();
            this.HideWorldInteraction();
            this.ScheduleTick(0.45);
            return;
        }
        let uiSysBB: ref<IBlackboard> = GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UI_System);
        let isInUiMenu: Bool = (IsDefined(uiSysBB) && uiSysBB.GetBool(GetAllBlackboardDefs().UI_System.IsInMenu)) || this.m_isCrtPopupOpen;
        if isInUiMenu {
            if !this.m_pausedByUiMenu {
                this.OnUiMenuChanged(true);
            }
        } else if this.m_pausedByUiMenu {
            this.OnUiMenuChanged(false);
        }
        if this.IsInSystemOrPauseMenu() || this.m_isCrtPopupOpen {
            this.SetSkipSpeechHintVisible(false);
            this.HideWorldInteraction();
            this.ScheduleTick(0.25);
            return;
        }

        let fullGameplay: Bool = this.IsInFullGameplayTier(player);
        if fullGameplay {
            if this.m_sessionReadyTicks < 100 {
                this.m_sessionReadyTicks += 1;
            }
            if this.m_sessionReadyTicks == 1 || this.m_sessionReadyTicks == 3 || this.m_sessionReadyTicks == 7 {
                this.SyncAudiowareEngineState(true);
            }
            if IsDefined(this.m_worldLock) {
                this.m_worldLock.SyncEnvironment(player);
                let loc: Int32 = this.m_worldLock.GetLocation();
                let pPos: Vector4 = player.GetWorldPosition();
                let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
                if loc == 1 {
                    let sh1: EntityID = this.EnsureAlleyShellSpawned();
                    let outOfAlleyBounds: Bool = pPos.Z < 678.50 || pPos.X < -1125.50 || pPos.X > -1114.50 || pPos.Y < 1724.50 || pPos.Y > 1798.50;
                    if outOfAlleyBounds && IsDefined(ses) && ses.IsSpawned(sh1) {
                        let ang1: EulerAngles;
                        ang1.Yaw = 0.00;
                        let safePos: Vector4 = (pPos.X >= -1124.50 && pPos.X <= -1115.50 && pPos.Y >= 1726.50 && pPos.Y <= 1796.50)
                            ? new Vector4(pPos.X, pPos.Y, 680.35, 1.00)
                            : new Vector4(-1120.00, 1736.50, 680.35, 1.00);
                        GameInstance.GetTeleportationFacility(game).Teleport(player, safePos, ang1);
                    }
                } else if loc == 2 {
                    let sh2: EntityID = this.EnsureGridShellSpawned();
                    if pPos.Z < -321.50 && IsDefined(ses) && ses.IsSpawned(sh2) {
                        let ang2: EulerAngles;
                        ang2.Yaw = 0.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1120.00, 1920.00, -319.65, 1.00), ang2);
                    }
                } else if loc == 3 {
                    let barCenter: Vector4 = new Vector4(1630.00, -798.50, 53.85, 1.00);
                    if this.ComputeDistanceSq(pPos, barCenter) > 484.00 || AbsF(pPos.Z - 53.85) > 4.00 {
                        let ang3: EulerAngles;
                        ang3.Yaw = -90.00;
                        let retBar: Vector4 = new Vector4(1620.00, -800.20, 53.90, 1.00);
                        GameInstance.GetTeleportationFacility(game).Teleport(player, retBar, ang3);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 4 || loc == 5 {
                    let zoneCenter: Vector4 = new Vector4(-1680.00, 2384.50, 18.30, 1.00);
                    if this.ComputeDistanceSq(pPos, zoneCenter) > 576.00 || AbsF(pPos.Z - 18.30) > 5.00 {
                        let ang45: EulerAngles;
                        ang45.Yaw = loc == 4 ? 58.00 : -148.90;
                        let ret45: Vector4 = loc == 4
                            ? new Vector4(-1671.80, 2383.50, 18.38, 1.00)
                            : new Vector4(-1686.00, 2386.10, 18.42, 1.00);
                        GameInstance.GetTeleportationFacility(game).Teleport(player, ret45, ang45);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 7 {
                    if pPos.Z < -23.50 || pPos.Z > -17.50 || pPos.X < -1444.00 || pPos.X > -1422.00 || pPos.Y < 134.00 || pPos.Y > 160.00 {
                        let ang7: EulerAngles;
                        ang7.Yaw = -70.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1434.80, 147.80, -21.55, 1.00), ang7);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 8 {
                    if pPos.Z < -29.50 || pPos.Z > -22.50 || pPos.X < -1413.00 || pPos.X > -1333.50 || pPos.Y < 126.00 || pPos.Y > 168.00 {
                        let ang8: EulerAngles;
                        ang8.Yaw = -90.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1405.80, 145.00, -26.55, 1.00), ang8);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 9 {
                    this.SetMikoshiVaultVariantActive(true);
                    let vaultFloorReady: Bool = this.HasStaticFloorNear(new Vector4(-1320.00, 141.40, -26.65, 1.00), -26.65, 1.50, 1.50);
                    if !vaultFloorReady && pPos.Z < -27.40 {
                        let ang9Wait: EulerAngles;
                        ang9Wait.Yaw = -90.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1320.00, 141.40, -26.55, 1.00), ang9Wait);
                    } else if pPos.Z < -32.80 || pPos.Z > -21.50 || pPos.X < -1326.50 || pPos.X > -1278.00 || pPos.Y < 122.00 || pPos.Y > 162.50 {
                        let ang9: EulerAngles;
                        ang9.Yaw = -90.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1320.00, 141.40, -26.55, 1.00), ang9);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 10 {
                    this.SetOrbitalStationActive(true);
                    let orbFloorReady: Bool = this.HasStaticFloorNear(new Vector4(4759.20, -1100.40, 1310.43, 1.00), 1310.43, 1.50, 1.80);
                    if !orbFloorReady && pPos.Z < 1309.60 {
                        let ang10Wait: EulerAngles;
                        ang10Wait.Yaw = -90.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(4759.20, -1100.40, 1310.58, 1.00), ang10Wait);
                    } else if pPos.Z < 1307.50 || pPos.Z > 1316.50 || pPos.X < 4754.50 || pPos.X > 4781.00 || pPos.Y < -1106.50 || pPos.Y > -1095.00 {
                        let ang10: EulerAngles;
                        ang10.Yaw = -90.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(4759.20, -1100.40, 1310.58, 1.00), ang10);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 11 {
                    if pPos.X >= -1000.00 {
                        if pPos.Z < 319.50 || pPos.Z > 332.00 || pPos.X < -716.00 || pPos.X > -679.00 || pPos.Y < 812.00 || pPos.Y > 852.00 {
                            let ang11: EulerAngles;
                            ang11.Yaw = -18.00;
                            GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-699.09, 822.77, 323.40, 1.00), ang11);
                            this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                        }
                    }
                } else if loc == 12 {
                    let sh12: EntityID = this.EnsureDeepGridShellSpawned();
                    if (pPos.Z < -482.50 || pPos.Z > -465.00 || pPos.X < -1130.50 || pPos.X > -1109.50 || pPos.Y < 2020.00 || pPos.Y > 2098.00)
                        && IsDefined(ses) && ses.IsSpawned(sh12) {
                        let ang12: EulerAngles;
                        ang12.Yaw = 0.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1120.00, 2028.00, -479.65, 1.00), ang12);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    }
                } else if loc == 13 {
                    if pPos.Z < -0.80 || pPos.Z > 32.00 || pPos.X < -2462.00 || pPos.X > -2390.00 || pPos.Y < 3508.00 || pPos.Y > 3566.00 {
                        let ang13: EulerAngles;
                        ang13.Yaw = 82.00;
                        GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-2406.50, 3533.00, 1.65, 1.00), ang13);
                        this.ShowRelicBanner(n"dc_msg_tape_bounds", "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario");
                    } else if this.HasStaticFloorNear(pPos, 1.50, 8.00, 4.00) {
                        let ground13: Float = this.FindFloorZInRange(pPos, 1.50, 8.00, 4.00);
                        if pPos.Z < (ground13 - 0.80) {
                            let ang13Fix: EulerAngles;
                            ang13Fix.Yaw = 82.00;
                            GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(pPos.X, pPos.Y, MaxF(0.65, ground13) + 0.16, 1.00), ang13Fix);
                        }
                    }
                }
            }
        }

        let phoneOpen: Bool = this.IsPhoneOverlayOpen();
        if phoneOpen || this.IsControllingDevice() {
            this.SetSkipSpeechHintVisible(false);
            this.HideDialogChoices();
            this.HideWorldInteraction();
        }

        if this.m_isPlayingDialogueSequence && !this.m_pausedByUiMenu {
            let simNow: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            if (Equals(this.m_speechSeqDelayId, GetInvalidDelayID()) && this.m_speechSeqRemaining <= 0.05)
                || (this.m_speechSeqExpectedDur > 0.00 && (simNow - this.m_speechStepStartedAt) > (this.m_speechSeqExpectedDur + 3.50)) {
                this.m_speechToken += 1;
                this.AdvanceSpeechSequence(this.m_speechToken, this.m_currentSpeechIndex + 1);
            }
        }

        if this.IsGameplayReady(player) && !phoneOpen && !this.IsUiBlockingWorldInput() {
            if !this.m_isPlayingDialogueSequence && this.m_pendingPostSpeechAction != 0 {
                let pendingAct: Int32 = this.m_pendingPostSpeechAction;
                this.m_pendingPostSpeechAction = 0;
                this.DispatchPostSpeechAction(pendingAct);
            }
            this.EnsureActiveDialogHubVisible();
        }

        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let p0Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_p0_done") > 0;
        let a1Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act01_done") > 0;
        let a2Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act02_done") > 0;
        let a3Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_act03_done") > 0;
        let curLoc: Int32 = IsDefined(this.m_worldLock) ? this.m_worldLock.GetLocation() : 0;
        let nextDelay: Float = 0.70;
        if p0Done && a1Done && a2Done && a3Done && (curLoc == 0 || curLoc >= 12) && IsDefined(this.m_act04) {
            nextDelay = this.m_act04.Tick(player, phoneOpen, fullGameplay);
        } else if p0Done && a1Done && a2Done && (curLoc == 0 || curLoc == 10 || curLoc == 11) && IsDefined(this.m_act03) {
            nextDelay = this.m_act03.Tick(player, phoneOpen, fullGameplay);
        } else if p0Done && a1Done && (curLoc == 0 || (curLoc >= 7 && curLoc <= 9)) && IsDefined(this.m_act02) {
            nextDelay = this.m_act02.Tick(player, phoneOpen, fullGameplay);
        } else if p0Done && IsDefined(this.m_act01) {
            nextDelay = this.m_act01.Tick(player, phoneOpen, fullGameplay);
        } else if IsDefined(this.m_act00) {
            nextDelay = this.m_act00.Tick(player, phoneOpen, fullGameplay);
        }
        this.TickPlayerSurgicalChair(player);
        if this.m_playerInSurgicalChair {
            nextDelay = MinF(nextDelay, 0.20);
        }
        if IsDefined(this.m_act01) {
            if this.m_labForceBar {
                this.m_act01.EnsureBarPropsAndActors(player);
                nextDelay = MinF(nextDelay, 0.25);
            } else if this.m_labForceClinic {
                this.m_act01.EnsureClinicPropsAndActors(player);
                nextDelay = MinF(nextDelay, 0.25);
            }
        }
        this.ScheduleTick(nextDelay);
    }
}

// ---------------------------------------------------------------------------
// Entrada de Jugador para Diálogos, Interacciones [F], Bloqueo Móvil y GracePeriod
// ---------------------------------------------------------------------------

public class DeadChannelInputListener extends IScriptable {
    public let m_player: wref<PlayerPuppet>;

    protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
        if !IsDefined(this.m_player) {
            return false;
        }
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(this.m_player.GetGame());
        if IsDefined(sys) && !sys.IsUiBlockingWorldInput() {
            let actionName: CName = ListenerAction.GetName(action);
            if sys.IsOffGridActive()
                && (Equals(actionName, n"PhoneInteract") || Equals(actionName, n"NotificationOpen") || Equals(actionName, n"NotificationOpenSMS")) {
                if ListenerAction.IsButtonJustPressed(action) {
                    sys.NotifyWirelessBlocked(false);
                }
                ListenerActionConsumer.Consume(consumer);
                return true;
            }
            if sys.IsDialogActive() {
                if Equals(actionName, n"ChoiceScrollUp")
                    || Equals(actionName, n"UI_MoveUp")
                    || Equals(actionName, n"dpad_up")
                    || Equals(actionName, n"UI_DPadUp")
                    || Equals(actionName, n"up_button")
                    || Equals(actionName, n"navigate_up")
                    || Equals(actionName, n"popup_navigate_up")
                    || Equals(actionName, n"option_switch_prev")
                    || Equals(actionName, n"NextWeapon")
                    || Equals(actionName, n"QuickMelee")
                    || Equals(actionName, n"UseConsumable")
                    || Equals(actionName, n"UseConsumable_Tutorial")
                    || Equals(actionName, n"DropCarriedObject")
                    || Equals(actionName, n"PickUpBodyFromTakedown") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.MoveDialogSelection(-1);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"ChoiceScrollDown")
                    || Equals(actionName, n"UI_MoveDown")
                    || Equals(actionName, n"dpad_down")
                    || Equals(actionName, n"UI_DPadDown")
                    || Equals(actionName, n"down_button")
                    || Equals(actionName, n"navigate_down")
                    || Equals(actionName, n"popup_navigate_down")
                    || Equals(actionName, n"option_switch_next")
                    || Equals(actionName, n"PreviousWeapon")
                    || Equals(actionName, n"IconicCyberware")
                    || Equals(actionName, n"CycleObjectives")
                    || Equals(actionName, n"CycleTrackedQuestEntry") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.MoveDialogSelection(1);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"mouse_wheel") {
                    let wheelVal: Float = ListenerAction.GetValue(action);
                    if wheelVal > 0.05 {
                        sys.MoveDialogSelection(-1);
                    } else if wheelVal < -0.05 {
                        sys.MoveDialogSelection(1);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"Keyboard_1") || Equals(actionName, n"WeaponSlot1") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.SelectDialogChoiceIndex(0);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"Keyboard_2") || Equals(actionName, n"WeaponSlot2") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.SelectDialogChoiceIndex(1);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"Keyboard_3") || Equals(actionName, n"WeaponSlot3") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.SelectDialogChoiceIndex(2);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"Keyboard_4") || Equals(actionName, n"WeaponSlot4") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.SelectDialogChoiceIndex(3);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"Keyboard_5") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.SelectDialogChoiceIndex(4);
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if Equals(actionName, n"Choice1") || Equals(actionName, n"ChoiceApply") || Equals(actionName, n"UI_Apply") {
                    if Equals(actionName, n"Choice1") && sys.IsNativeInteractionHubBlocking() {
                        return false;
                    }
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.OnDialogConfirmPressed();
                    } else if ListenerAction.IsButtonJustReleased(action) {
                        sys.ConfirmSelectedDialogChoice();
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
            } else if sys.IsSkippableSpeechPlaying() {
                if Equals(actionName, n"SceneFastForward")
                    || Equals(actionName, n"FastForward_Hold")
                    || Equals(actionName, n"Choice1")
                    || Equals(actionName, n"ChoiceApply") {
                    if ListenerAction.IsButtonJustPressed(action) {
                        sys.SkipCurrentSpeechStep();
                    }
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
            } else if sys.IsInteractionActive() && Equals(actionName, n"Choice1") {
                if ListenerAction.IsButtonJustPressed(action) {
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
                if ListenerAction.IsButtonJustReleased(action) && sys.TryHandleWorldInteractionInput() {
                    ListenerActionConsumer.Consume(consumer);
                    return true;
                }
            }
        }
        return false;
    }
}

@addField(PlayerPuppet)
private let m_dcInputListener: ref<DeadChannelInputListener>;

@addMethod(PlayerPuppet)
private final func SetDeadChannelInputListeners(attach: Bool) -> Void {
    if IsDefined(this.m_dcInputListener) {
        this.UnregisterInputListener(this.m_dcInputListener);
        this.m_dcInputListener.m_player = null;
        this.m_dcInputListener = null;
    }
    if !attach {
        return;
    }
    let actions: array<CName> = [
        n"Choice1",
        n"ChoiceApply",
        n"UI_Apply",
        n"ChoiceScrollUp",
        n"UI_MoveUp",
        n"dpad_up",
        n"UI_DPadUp",
        n"up_button",
        n"navigate_up",
        n"popup_navigate_up",
        n"option_switch_prev",
        n"NextWeapon",
        n"QuickMelee",
        n"UseConsumable",
        n"UseConsumable_Tutorial",
        n"DropCarriedObject",
        n"PickUpBodyFromTakedown",
        n"ChoiceScrollDown",
        n"UI_MoveDown",
        n"dpad_down",
        n"UI_DPadDown",
        n"down_button",
        n"navigate_down",
        n"popup_navigate_down",
        n"option_switch_next",
        n"PreviousWeapon",
        n"IconicCyberware",
        n"CycleObjectives",
        n"CycleTrackedQuestEntry",
        n"mouse_wheel",
        n"Keyboard_1",
        n"Keyboard_2",
        n"Keyboard_3",
        n"Keyboard_4",
        n"Keyboard_5",
        n"WeaponSlot1",
        n"WeaponSlot2",
        n"WeaponSlot3",
        n"WeaponSlot4",
        n"PhoneInteract",
        n"NotificationOpen",
        n"NotificationOpenSMS",
        n"SceneFastForward",
        n"FastForward_Hold"
    ];
    let listener: ref<DeadChannelInputListener> = new DeadChannelInputListener();
    listener.m_player = this;
    this.m_dcInputListener = listener;
    for act in actions {
        this.RegisterInputListener(listener, act);
    }
}

@wrapMethod(PlayerPuppet)
protected cb func OnGameAttached() -> Bool {
    let res: Bool = wrappedMethod();
    this.SetDeadChannelInputListeners(true);
    return res;
}

@wrapMethod(PlayerPuppet)
protected cb func OnMakePlayerVisibleAfterSpawn(evt: ref<EndGracePeriodAfterSpawn>) -> Bool {
    let res: Bool = wrappedMethod(evt);
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(this.GetGame());
    if IsDefined(sys) {
        sys.OnPlayerSpawnGraceEnded();
    }
    return res;
}

@wrapMethod(PlayerPuppet)
protected cb func OnDetach() -> Bool {
    this.SetDeadChannelInputListeners(false);
    return wrappedMethod();
}

// ---------------------------------------------------------------------------
// Mapa del Mundo [M] y Ruta GPS Amarilla
// ---------------------------------------------------------------------------

@addMethod(WorldMapMenuGameController)
public final func DcTryAutoTrack(ctrl: ref<BaseWorldMapMappinController>) -> Void {
    if !IsDefined(ctrl) || ctrl.IsTracked() {
        return;
    }
    if this.IsFastTravelEnabled() || this.IsDelamainTaxiEnabled() {
        return;
    }
    let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(GetGameInstance());
    if IsDefined(ms) && !IsDefined(ms.GetMappin(ms.GetManuallyTrackedMappinID())) {
        let mappin: wref<IMappin> = ctrl.GetMappin();
        if IsDefined(mappin) && this.CanQuestTrackMappin(mappin) && !this.IsMappinQuestTracked(mappin) {
            this.UntrackCustomPositionMappin();
            this.TrackQuestMappin(ctrl);
        }
    }
}

@wrapMethod(WorldMapMenuGameController)
protected cb func OnInitialize() -> Bool {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) {
        sys.SetActiveWorldMap(this, false);
    }
    return wrappedMethod();
}

@wrapMethod(WorldMapMenuGameController)
protected cb func OnRemovePreloader(widget: wref<inkWidget>) -> Bool {
    let res: Bool = wrappedMethod(widget);
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) {
        sys.SetActiveWorldMap(this, true);
    }
    return res;
}

@wrapMethod(WorldMapMenuGameController)
protected cb func OnUninitialize() -> Bool {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) {
        sys.SetActiveWorldMap(null, false);
    }
    return wrappedMethod();
}

@addField(BaseWorldMapMappinController)
private let m_dcPinCache: Int32;

@addMethod(BaseWorldMapMappinController)
private final func IsDeadChannelOwnMappin() -> Bool {
    if this.m_dcPinCache != 0 {
        return this.m_dcPinCache == 2;
    }
    if this.IsExactlyA(n"WorldMapPlayerMappinController") {
        this.m_dcPinCache = 1;
        return false;
    }
    let mappin: wref<IMappin> = this.GetMappin();
    if !IsDefined(mappin) || NotEquals(mappin.GetVariant(), gamedataMappinVariant.DefaultQuestVariant) {
        this.m_dcPinCache = 1;
        return false;
    }
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDeadChannelMappin(mappin) {
        this.m_dcPinCache = 2;
        return true;
    }
    this.m_dcPinCache = 1;
    return false;
}

@wrapMethod(BaseWorldMapMappinController)
protected cb func OnIntro() -> Bool {
    this.m_dcPinCache = 0;
    let res: Bool = wrappedMethod();
    if this.IsDeadChannelOwnMappin() {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
        if IsDefined(sys) {
            sys.NotifyWorldMapMappinReady(this);
        }
    }
    return res;
}

@wrapMethod(BaseWorldMapMappinController)
private final func GetDesiredOpacityAndInteractivity(out opacity: Float, out interactive: Bool) -> Void {
    wrappedMethod(opacity, interactive);
    if this.IsDeadChannelOwnMappin() {
        interactive = true;
        opacity = 1.00;
        this.isVisibleInFilterAndZoom = true;
    }
}

@wrapMethod(BaseWorldMapMappinController)
protected func ComputeRootState() -> CName {
    let st: CName = wrappedMethod();
    if this.IsDeadChannelOwnMappin() {
        return n"Quest";
    }
    return st;
}

@wrapMethod(WorldMapTooltipController)
public func SetData(const data: script_ref<WorldMapTooltipData>, menu: ref<WorldMapMenuGameController>) -> Void {
    wrappedMethod(data, menu);
    let mappin: wref<IMappin> = Deref(data).mappin;
    if IsDefined(mappin) && Equals(mappin.GetVariant(), gamedataMappinVariant.DefaultQuestVariant) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
        if IsDefined(sys) && sys.IsDeadChannelMappin(mappin) {
            inkTextRef.SetText(this.m_titleText, sys.GetMappinTitle());
            inkTextRef.SetText(this.m_descText, sys.GetMappinDesc());
            inkWidgetRef.SetVisible(this.m_descText, true);
            this.GetRootWidget().SetState(n"Quest");
        }
    }
}

@wrapMethod(WorldMappinsContainerController)
public func CreateMappinUIProfile(mappin: wref<IMappin>, mappinVariant: gamedataMappinVariant, customData: ref<MappinControllerCustomData>) -> MappinUIProfile {
    if IsDefined(mappin) && Equals(mappinVariant, gamedataMappinVariant.DefaultQuestVariant) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
        if IsDefined(sys) && sys.IsDeadChannelMappin(mappin) {
            return MappinUIProfile.Create(
                r"base\\gameplay\\gui\\widgets\\mappins\\quest\\default_mappin.inkwidget",
                t"MappinUISpawnProfile.Always",
                t"WorldMappinUIProfile.Quest"
            );
        }
    }
    return wrappedMethod(mappin, mappinVariant, customData);
}

@wrapMethod(MinimapContainerController)
public func CreateMappinUIProfile(mappin: wref<IMappin>, mappinVariant: gamedataMappinVariant, customData: ref<MappinControllerCustomData>) -> MappinUIProfile {
    if IsDefined(mappin) && Equals(mappinVariant, gamedataMappinVariant.DefaultQuestVariant) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
        if IsDefined(sys) && sys.IsDeadChannelMappin(mappin) {
            return MappinUIProfile.Create(
                r"base\\gameplay\\gui\\widgets\\minimap\\minimap_quest_mappin.inkwidget",
                t"MappinUISpawnProfile.Always",
                t"MinimapMappinUIProfile.Quest"
            );
        }
    }
    return wrappedMethod(mappin, mappinVariant, customData);
}

@wrapMethod(QuestMappinController)
protected cb func OnIntro() -> Bool {
    let res: Bool = wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDeadChannelMappin(this.m_mappin) {
        this.SetIgnorePriority(true);
        this.OverrideClamp(true);
        this.OverrideClampX(true);
        this.OverrideClampY(true);
        this.SetRootVisible(!sys.IsUiBlockingWorldInput());
        inkWidgetRef.SetVisible(this.iconWidget, true);
        inkWidgetRef.SetOpacity(this.iconWidget, 1.00);
        if inkWidgetRef.IsValid(this.distanceText) {
            inkWidgetRef.SetVisible(this.distanceText, !this.isCurrentlyClamped);
        }
        this.GetRootWidget().SetState(n"Quest");
    }
    return res;
}

@wrapMethod(QuestMappinController)
protected cb func OnUpdate() -> Bool {
    let res: Bool = wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDeadChannelMappin(this.m_mappin) {
        let showPin: Bool = !sys.IsUiBlockingWorldInput();
        this.SetIgnorePriority(true);
        this.OverrideClamp(true);
        this.OverrideClampX(true);
        this.OverrideClampY(true);
        this.SetRootVisible(showPin);
        inkWidgetRef.SetVisible(this.iconWidget, true);
        inkWidgetRef.SetOpacity(this.iconWidget, 1.00);
        if inkWidgetRef.IsValid(this.distanceText) {
            inkWidgetRef.SetVisible(this.distanceText, showPin && !this.isCurrentlyClamped);
        }
        this.GetRootWidget().SetState(n"Quest");
    }
    return res;
}

@wrapMethod(MinimapQuestMappinController)
protected func Intro() -> Void {
    wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDeadChannelMappin(this.GetMappin()) {
        this.SetForceHide(false);
        this.SetForceShow(true);
        inkImageRef.SetTexturePart(this.iconWidget, MappinUIUtils.MappinToTexturePart(gamedataMappinVariant.DefaultQuestVariant));
        this.UpdateClamping();
        this.UpdateRootState();
    }
}

@wrapMethod(MinimapQuestMappinController)
protected func Update() -> Void {
    wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDeadChannelMappin(this.GetMappin()) {
        this.SetForceHide(false);
        this.SetForceShow(true);
        this.UpdateClamping();
        this.UpdateRootState();
        this.UpdateAboveBelowVerticalRelation();
    }
}

@wrapMethod(MinimapQuestMappinController)
protected final func UpdateIcon() -> Void {
    wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDeadChannelMappin(this.GetMappin()) {
        inkImageRef.SetTexturePart(this.iconWidget, MappinUIUtils.MappinToTexturePart(gamedataMappinVariant.DefaultQuestVariant));
    }
}

// ---------------------------------------------------------------------------
// Control de Visibilidad de Diálogos (dialogWidgetGameController + LinearWipe_0)
// ---------------------------------------------------------------------------

@addMethod(dialogWidgetGameController)
public final func DcEnsureVisible() -> Void {
    let root: wref<inkWidget> = this.GetRootWidget();
    if IsDefined(root) {
        root.SetVisible(true);
        root.SetOpacity(1.00);
        let parent: wref<inkWidget> = root.GetParentWidget();
        if IsDefined(parent) {
            parent.SetVisible(true);
            parent.SetOpacity(1.00);
        }
    }
}

@addMethod(dialogWidgetGameController)
public final func DcSyncAndReveal(hubsVar: Variant, hubId: Int32, selectedIdx: Int32) -> Void {
    this.OnDialogsData(hubsVar);
    this.OnDialogsActivateHub(hubId);
    this.OnDialogsSelectIndex(selectedIdx);
    this.DcEnsureVisible();
}

@addMethod(dialogWidgetGameController)
public final func DcForceClose() -> Void {
    let empty: DialogChoiceHubs;
    this.OnDialogsData(ToVariant(empty));
    this.OnDialogsActivateHub(-1);
    let root: wref<inkWidget> = this.GetRootWidget();
    if IsDefined(root) {
        root.SetVisible(false);
    }
}

@addMethod(dialogWidgetGameController)
public final func DcIsVisuallyOpen() -> Bool {
    let root: wref<inkWidget> = this.GetRootWidget();
    return this.m_AreDialogsOpen && IsDefined(root) && root.IsVisible() && root.GetOpacity() > 0.50;
}

@wrapMethod(InteractionUIBase)
protected cb func OnDialogsData(value: Variant) -> Bool {
    if IsDefined(this as dialogWidgetGameController) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
        if IsDefined(sys) && sys.IsDialogActive() {
            let incoming: DialogChoiceHubs = FromVariant<DialogChoiceHubs>(value);
            if ArraySize(incoming.choiceHubs) == 0 || !sys.IsOurDialogHubIdPublic(incoming.choiceHubs[0].id) {
                (this as dialogWidgetGameController).DcEnsureVisible();
                return true;
            }
        }
    }
    return wrappedMethod(value);
}

@wrapMethod(dialogWidgetGameController)
protected cb func OnDialogsActivateHub(activeHubId: Int32) -> Bool {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDialogActive() && !sys.IsOurDialogHubIdPublic(activeHubId) {
        this.DcEnsureVisible();
        return true;
    }
    return wrappedMethod(activeHubId);
}

@wrapMethod(dialogWidgetGameController)
protected cb func OnDialogsSelectIndex(index: Int32) -> Bool {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDialogActive() && index < 0 {
        return true;
    }
    return wrappedMethod(index);
}

@wrapMethod(dialogWidgetGameController)
protected cb func OnInitialize() -> Bool {
    let res: Bool = wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) {
        sys.SetDialogWidgetController(this);
    }
    return res;
}

@wrapMethod(dialogWidgetGameController)
protected cb func OnUninitialize() -> Bool {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) {
        sys.SetDialogWidgetController(null);
    }
    return wrappedMethod();
}

@wrapMethod(dialogWidgetGameController)
protected func OnInteractionsChanged() -> Void {
    wrappedMethod();
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDialogActive() {
        this.DcEnsureVisible();
    }
}

@wrapMethod(DialogChoiceLogicController)
protected cb func OnInitialize() -> Bool {
    let res: Bool = wrappedMethod();
    if IsDefined(this.m_InActiveTextRoot) {
        this.m_InActiveTextRoot.SetEffectEnabled(inkEffectType.LinearWipe, n"LinearWipe_0", true);
        this.m_InActiveTextRoot.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", 0.00);
    }
    if IsDefined(this.m_SelectedBg) {
        this.m_SelectedBg.SetEffectEnabled(inkEffectType.LinearWipe, n"LinearWipe_0", true);
        this.m_SelectedBg.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", 0.00);
    }
    if IsDefined(this.m_SelectedBgJohnny) {
        this.m_SelectedBgJohnny.SetEffectEnabled(inkEffectType.LinearWipe, n"LinearWipe_0", true);
        this.m_SelectedBgJohnny.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", 0.00);
    }
    return res;
}

@wrapMethod(DialogChoiceLogicController)
public final func AnimateSelection() -> Void {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsDialogActive() {
        this.m_isPreserveSelectionFadeOut = false;
        let r: wref<inkWidget> = this.GetRootWidget();
        if IsDefined(r) {
            r.SetVisible(true);
            r.SetOpacity(1.00);
        }
    }
    if !this.m_isPreserveSelectionFadeOut && this.m_isSelected && !this.m_prevIsSelected && IsDefined(this.m_InActiveTextRoot) {
        let curWipe: Float = this.m_InActiveTextRoot.GetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition");
        if curWipe > 0.90 {
            this.m_InActiveTextRoot.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", 0.00);
        }
    }
    wrappedMethod();
    if !this.m_isPreserveSelectionFadeOut && Equals(this.m_prevIsSelected, this.m_isSelected) {
        let targetWipe: Float = this.m_isSelected ? 1.00 : 0.00;
        if (!IsDefined(this.m_animSelectedBgProxy) || !this.m_animSelectedBgProxy.IsPlaying()) && IsDefined(this.m_SelectedBg) {
            this.m_SelectedBg.SetEffectEnabled(inkEffectType.LinearWipe, n"LinearWipe_0", true);
            this.m_SelectedBg.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", targetWipe);
        }
        if (!IsDefined(this.m_animSelectedJohnnyBgProxy) || !this.m_animSelectedJohnnyBgProxy.IsPlaying()) && IsDefined(this.m_SelectedBgJohnny) {
            this.m_SelectedBgJohnny.SetEffectEnabled(inkEffectType.LinearWipe, n"LinearWipe_0", true);
            this.m_SelectedBgJohnny.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", targetWipe);
        }
        if (!IsDefined(this.m_animActiveTextProxy) || !this.m_animActiveTextProxy.IsPlaying()) && IsDefined(this.m_InActiveTextRoot) {
            this.m_InActiveTextRoot.SetEffectEnabled(inkEffectType.LinearWipe, n"LinearWipe_0", true);
            this.m_InActiveTextRoot.SetEffectParamValue(inkEffectType.LinearWipe, n"LinearWipe_0", n"transition", targetWipe);
        }
    }
}

// ---------------------------------------------------------------------------
// Protección de Articulación Facial durante el Habla (ReactionManagerComponent)
// ---------------------------------------------------------------------------

@wrapMethod(ReactionManagerComponent)
protected cb func OnResetFacialEvent(evt: ref<ResetFacialEvent>) -> Bool {
    let owner: ref<GameObject> = this.GetOwner();
    if IsDefined(owner) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(owner.GetGame());
        if IsDefined(sys) && sys.IsActiveLipSyncEntity(owner.GetEntityID()) {
            return true;
        }
    }
    return wrappedMethod(evt);
}

// ---------------------------------------------------------------------------
// Silenciado Total de Barks / Diálogos Vanilla en NPCs Propios de Canal Muerto
// ---------------------------------------------------------------------------

@addMethod(ScriptedPuppet)
public final func DeadChannelDisableVanillaBarActor() -> Void {
    if IsDefined(this.m_interactionComponent) {
        this.m_interactionComponent.Toggle(false);
    }
    let ic: ref<IComponent> = this.FindComponentByName(n"interactions");
    if IsDefined(ic) {
        ic.Toggle(false);
    }
}

@wrapMethod(GameObject)
public final static func PlayVoiceOver(
    self: ref<GameObject>,
    voName: CName,
    debugInitialContext: CName,
    opt delay: Float,
    opt answeringEntityID: EntityID,
    opt canPlayInVehicle: Bool
) -> DelayID {
    if IsDefined(self) {
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) && des.IsTagged(self.GetEntityID(), n"DeadChannelNPC") {
            return GetInvalidDelayID();
        }
        let otherNpc: ref<NPCPuppet> = self as NPCPuppet;
        if IsDefined(otherNpc) && otherNpc.IsAttached() && otherNpc.IsVendor() {
            let dcSys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(self.GetGame());
            if IsDefined(dcSys) && dcSys.IsOffGridActive() && IsDefined(dcSys.m_worldLock) && dcSys.m_worldLock.GetLocation() == 3 {
                return GetInvalidDelayID();
            }
        }
    }
    return wrappedMethod(self, voName, debugInitialContext, delay, answeringEntityID, canPlayInVehicle);
}
