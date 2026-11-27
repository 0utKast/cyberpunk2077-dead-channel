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
    public let fromBdTransition: Bool;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.ProcessTeleportPrewarm(this.token, this.destPos, this.destYaw, this.destLocation, this.postActionId, this.attempt, this.fromBdTransition);
        }
    }
}

public class DeadChannelBdTeleportExecCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;
    public let destPos: Vector4;
    public let destYaw: Float;
    public let destLocation: Int32;
    public let postActionId: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.ExecuteBdTeleportStep(this.token, this.destPos, this.destYaw, this.destLocation, this.postActionId);
        }
    }
}

public class DeadChannelBdRevealCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.OnBdRevealTimer(this.token);
        }
    }
}

public class DeadChannelBdNarrStartCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.StartBdNarratorNow(this.token);
        }
    }
}

public class DeadChannelBdHideDoneCallback extends DelayCallback {
    public let system: wref<DeadChannelSystem>;
    public let token: Int32;

    public func Call() -> Void {
        if IsDefined(this.system) {
            this.system.HideBdOverlayAfterFade(this.token);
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

    // Transiciones diegéticas BD / Cinta Analógica 1986-X con narrador
    private let m_bdOverlay: wref<DeadChannelBdTransitionWidget>;
    private let m_bdTransitionActive: Bool;
    private let m_bdTransitionStartedAt: Float;
    private let m_bdTeleportDone: Bool;
    private let m_bdPendingReveal: Bool;
    private let m_bdPendingPostActionId: Int32;
    private let m_bdPendingVoiceEvt: CName;
    private let m_bdPendingFallbackDur: Float;
    private let m_bdNarrEvent: CName;
    private let m_bdNarrBackend: Int32;
    private let m_bdNarrVariant: CName;
    private let m_bdNarrEntity: EntityID;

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
        this.m_bdTransitionActive = false;
        this.m_bdTransitionStartedAt = 0.00;
        this.m_bdTeleportDone = false;
        this.m_bdPendingReveal = false;
        this.m_bdPendingPostActionId = 0;
        this.m_bdPendingVoiceEvt = n"None";
        this.m_bdPendingFallbackDur = 0.00;
        this.m_bdNarrEvent = n"None";
        this.m_bdNarrBackend = 0;
        this.m_bdNarrVariant = n"None";
        this.m_bdNarrEntity = new EntityID();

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
        this.CancelBdTransition();
        this.m_bdOverlay = null;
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
        if this.m_bdTransitionActive {
            this.RequestDelayedCheckpoint(1.50);
            return;
        }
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

    public final func RegisterBdOverlay(widget: ref<DeadChannelBdTransitionWidget>) -> Void {
        let cur: ref<DeadChannelBdTransitionWidget> = this.m_bdOverlay;
        if IsDefined(cur) && !Equals(cur, widget) {
            cur.ForceHide();
        }
        this.m_bdOverlay = widget;
        if IsDefined(widget) && !this.m_bdTransitionActive {
            widget.ForceHide();
        }
    }

    public final func UnregisterBdOverlay(widget: ref<DeadChannelBdTransitionWidget>) -> Void {
        let cur: ref<DeadChannelBdTransitionWidget> = this.m_bdOverlay;
        if IsDefined(cur) && Equals(cur, widget) {
            cur.ForceHide();
            this.m_bdOverlay = null;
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

    private final func StopBdNarrAudio() -> Void {
        if IsNameValid(this.m_bdNarrEvent) && NotEquals(this.m_bdNarrEvent, n"None") && this.m_bdNarrBackend != 0 {
            let speakerName: CName = StringToName(this.GetLoc(n"dc_speaker_narrator", "Narrador"));
            DeadChannelAudioBridge.StopSpeech(
                this.GetGameInstance(),
                this.m_bdNarrBackend,
                this.m_bdNarrEvent,
                this.m_bdNarrVariant,
                this.m_bdNarrEntity,
                speakerName
            );
        }
        this.m_bdNarrEvent = n"None";
        this.m_bdNarrBackend = 0;
        this.m_bdNarrVariant = n"None";
        this.m_bdNarrEntity = new EntityID();
    }

    private final func CancelBdTransitionInternal(bumpToken: Bool) -> Void {
        if bumpToken {
            this.m_teleportToken += 1;
        }
        this.StopBdNarrAudio();
        this.HideActiveSpeechStepSubtitle();
        this.SetSkipSpeechHintVisible(false);
        this.m_bdTransitionActive = false;
        this.m_bdTransitionStartedAt = 0.00;
        this.m_bdTeleportDone = false;
        this.m_bdPendingReveal = false;
        this.m_bdPendingPostActionId = 0;
        this.m_bdPendingVoiceEvt = n"None";
        this.m_bdPendingFallbackDur = 0.00;
        if IsDefined(this.m_bdOverlay) {
            this.m_bdOverlay.ForceHide();
        }
    }

    public final func CancelBdTransition() -> Void {
        this.CancelBdTransitionInternal(true);
    }

    private final func ResolveBdTransitionMetadata(
        destLocation: Int32,
        postActionId: Int32,
        out voiceEvt: CName,
        out titleStr: String,
        out narrStr: String,
        out fallbackDur: Float
    ) -> Void {
        if destLocation == 0 {
            voiceEvt = n"dc_bd_return_kabuki";
            titleStr = this.GetLoc(n"dc_bd_title_return_kabuki", "DESACOPLANDO CINTA // KABUKI, NIGHT CITY (2077)");
            narrStr = this.GetLoc(n"dc_bd_narr_return_kabuki", "Desacoplando la bobina magnética 1986-X. La estática analógica se repliega sobre los cables de cobre y regresas bajo la lluvia del viaducto de Kabuki en el año 2077.");
            fallbackDur = 13.24;
            return;
        }
        if destLocation == 1 {
            if postActionId == 101 {
                voiceEvt = n"dc_bd_enter_p0_greydock";
                titleStr = this.GetLoc(n"dc_bd_title_p0_greydock", "PISTA 00 // DÁRSENA GRIS (OCTUBRE 1984)");
                narrStr = this.GetLoc(n"dc_bd_narr_p0_greydock", "Enlace analógico activo. Bobina 1986-X, Pista Cero. Despiertas dentro de la piel de Vance Kovacs en octubre de 1984. Hace apenas un año vivías conectado a La Rejilla —un universo digital de datos y velocidad sin límites junto a Clara— hasta que una micotoxina te quemó las vías hacia la Red, borró tu última noche y te arrojó arruinado a Dársena Gris.");
                fallbackDur = 28.18;
            } else {
                voiceEvt = n"dc_bd_enter_a1_greydock";
                titleStr = this.GetLoc(n"dc_bd_title_a1_greydock", "PISTA 01 // LÍNEA DE COBRE DE DÁRSENA GRIS (1984)");
                narrStr = this.GetLoc(n"dc_bd_narr_a1_greydock", "Bobina magnética en marcha: Pista Uno en línea. Regresas al pellejo cansado de Vance Kovacs bajo la lluvia de Dársena Gris. Tras superar la prueba del Nodo de Hielo, el misterioso cliente ha reservado ya la mesa clandestina del doctor Koga para reconstruir tus sinapsis... pero exige cerrar los términos frente a frente antes de anestesiarte.");
                fallbackDur = 21.80;
            }
            return;
        }
        if destLocation == 2 {
            voiceEvt = n"dc_bd_enter_grid_zero";
            titleStr = this.GetLoc(n"dc_bd_title_grid_zero", "SECTOR CERO // RETÍCULA MONOCROMA");
            narrStr = this.GetLoc(n"dc_bd_narr_grid_zero", "Pulso Kuang-0 fijado. Por primera vez desde el envenenamiento, Vance Kovacs abandona el peso de la carne y vuelve a pisar La Rejilla: un horizonte monocromo de líneas puras suspendido fuera del tiempo y lejos de todo ruido.");
            fallbackDur = 16.37;
            return;
        }
        if destLocation == 3 {
            voiceEvt = n"dc_bd_enter_bar";
            titleStr = this.GetLoc(n"dc_bd_title_bar", "EMPALME 01 // BAR EL FARO ROTO");
            narrStr = this.GetLoc(n"dc_bd_narr_bar", "Empalme cero-uno. Cruzas el umbral de El Faro Roto dejando atrás el aguacero del callejón. Aquí el humo de tabaco sintético y los viejos tableros de madera protegen la única zona neutral del muelle donde nadie graba conversaciones.");
            fallbackDur = 15.44;
            return;
        }
        if destLocation == 4 {
            voiceEvt = n"dc_bd_enter_alley";
            titleStr = this.GetLoc(n"dc_bd_title_alley", "EMPALME 02 // PATIO DE CARGA TRASERO");
            narrStr = this.GetLoc(n"dc_bd_narr_alley", "Empalme cero-dos. Sales por la puerta trasera hacia el patio de mercancías bajo la lluvia. Allí aguardan Goro y los sicarios del viejo sindicato que te envenenó: saben que si el doctor Koga te devuelve los nervios esta noche, recordarás quién firmó tu caída.");
            fallbackDur = 16.26;
            return;
        }
        if destLocation == 5 {
            voiceEvt = n"dc_bd_enter_clinic";
            titleStr = this.GetLoc(n"dc_bd_title_clinic", "EMPALME 03 // CLÍNICA NERVIOSA DEL DR. KOGA");
            narrStr = this.GetLoc(n"dc_bd_narr_clinic", "Empalme cero-tres. Desciendes bajo el hormigón del muelle hacia el sótano helado del doctor Koga. Aquí no existen los diagnósticos por red ni los bisturíes conectados: solo nitrógeno líquido, placas de grafeno puro y la última oportunidad de volver a caminar por el mundo digital.");
            fallbackDur = 19.64;
            return;
        }
        if destLocation == 6 {
            voiceEvt = n"dc_bd_enter_mercer";
            titleStr = this.GetLoc(n"dc_bd_title_mercer", "EMPALME 04 // SALA PRIVADA DEL CORONEL MERCER");
            narrStr = this.GetLoc(n"dc_bd_narr_mercer", "Empalme cero-cuatro. Tras el quirófano aguarda una estancia ciega sin ventanas ni cobertura. Dentro espera el Coronel Mercer: el oficial que acaba de financiar tus nervios nuevos... pero cuyo auténtico objetivo dentro de la Pirámide Sensora pondrá en duda por qué quiso devolverte a La Rejilla.");
            fallbackDur = 19.06;
            return;
        }
        if destLocation == 7 {
            voiceEvt = n"dc_bd_enter_sensora_ctrl";
            titleStr = this.GetLoc(n"dc_bd_title_sensora_ctrl", "PISTA 02 // PIRÁMIDE SENSORA: SALA TÉCNICA");
            narrStr = this.GetLoc(n"dc_bd_narr_sensora_ctrl", "Enlace analógico fijado: Pista Dos de 1986-X. Con las sinapsis recién reparadas por el doctor Koga, Vance Kovacs y Sable descienden por conductos de servicio olvidados bajo la Pirámide Sensora. Ninguna señal inalámbrica atraviesa sus muros de cobre... y abajo aguarda la División Ginebra dispuesta a disparar contra cualquier intruso.");
            fallbackDur = 24.90;
            return;
        }
        if destLocation == 8 {
            voiceEvt = n"dc_bd_enter_sensora_hall";
            titleStr = this.GetLoc(n"dc_bd_title_sensora_hall", "EMPALME 05 // GALERÍA DE SEGURIDAD GINEBRA");
            narrStr = this.GetLoc(n"dc_bd_narr_sensora_hall", "Empalme cero-cinco. Ciclas la esclusa pesada y desciendes al subnivel de seguridad frente a las patrullas armadas de Ginebra.");
            fallbackDur = 7.78;
            return;
        }
        if destLocation == 9 {
            voiceEvt = n"dc_bd_enter_sensora_vault";
            titleStr = this.GetLoc(n"dc_bd_title_sensora_vault", "EMPALME 06 // BÓVEDA CRIOGÉNICA DE SENSORA");
            narrStr = this.GetLoc(n"dc_bd_narr_sensora_vault", "Empalme cero-seis. Columnas de vapor blanco envuelven la bóveda donde descansa la mente digitalizada de Elias «Hex» Ward: el mentor que enseñó a Cero a conquistar La Rejilla, reducido hoy a un casete de silicio de solo lectura.");
            fallbackDur = 15.54;
            return;
        }
        if destLocation == 10 {
            voiceEvt = n"dc_bd_enter_orbital";
            titleStr = this.GetLoc(n"dc_bd_title_orbital", "PISTA 03 // AGUJA ORBITAL SOLSTICIO");
            narrStr = this.GetLoc(n"dc_bd_narr_orbital", "Relé analógico fijado: Pista Tres de 1986-X. El fideicomiso clandestino sube a Vance y a Sable hasta 200 kilómetros sobre el Pacífico: la Aguja Solsticio. Tras el mirador espacial espera el Coronel Mercer... pero algo en su propia cabeza empieza a fallar.");
            fallbackDur = 20.44;
            return;
        }
        if destLocation == 11 {
            voiceEvt = n"dc_bd_enter_villa";
            titleStr = this.GetLoc(n"dc_bd_title_villa", "EMPALME 07 // ÁTICO DE VILLA MARFIL");
            narrStr = this.GetLoc(n"dc_bd_narr_villa", "Empalme cero-siete. Cruzas la esclusa presurizada desde el acero espacial hasta el silencio aristocrático de Villa Marfil: madera tallada, oro frío y lluvia artificial tras ventanales imposibles.");
            fallbackDur = 13.46;
            return;
        }
        if destLocation == 12 {
            voiceEvt = n"dc_bd_enter_deep_grid";
            titleStr = this.GetLoc(n"dc_bd_title_deep_grid", "PISTA 04 // LA REJILLA PROFUNDA (NÚCLEO 1984)");
            narrStr = this.GetLoc(n"dc_bd_narr_deep_grid", "Brecha analógica final: Pista Cuatro de 1986-X. Gracias a los nervios reconstruidos por Koga y a tu vieja cuña maestra, desciendes 480 metros bajo Night City hasta el núcleo primitivo de La Rejilla Profunda. Allí Escarcha ha alzado tres muros de Hielo Negro para custodiar la frontera hacia Clara.");
            fallbackDur = 21.96;
            return;
        }
        voiceEvt = n"dc_bd_enter_ash_shore";
        titleStr = this.GetLoc(n"dc_bd_title_ash_shore", "EMPALME FINAL // LA ORILLA DE CENIZA");
        narrStr = this.GetLoc(n"dc_bd_narr_ash_shore", "Empalme final más allá del Muro Fronterizo. Desaparecen los cables, el acero y la oscuridad de La Rejilla Profunda. Bajo tus botas suenan arena húmeda y olas grises envueltas en niebla... y junto al faro ámbar aguarda Clara.");
        fallbackDur = 15.81;
    }

    public final func IsBdTransitionSkippable() -> Bool {
        if !this.m_bdTransitionActive || !this.m_bdTeleportDone {
            return false;
        }
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        return (nowSim - this.m_bdTransitionStartedAt) >= 1.20;
    }

    public final func SkipActiveBdTransition() -> Bool {
        if !this.IsBdTransitionSkippable() {
            return false;
        }
        let game: GameInstance = this.GetGameInstance();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_hover");
        }
        this.m_interactionGuardUntil = MaxF(this.m_interactionGuardUntil, nowSim + 0.65);
        this.FinishBdReveal(this.m_teleportToken);
        return true;
    }

    public final func PrewarmAndTeleport(destPos: Vector4, destYaw: Float, destLocation: Int32, postActionId: Int32) -> Void {
        this.PrewarmAndTeleportEx(destPos, destYaw, destLocation, postActionId, true);
    }

    public final func PrewarmAndTeleportEx(destPos: Vector4, destYaw: Float, destLocation: Int32, postActionId: Int32, useBdTransition: Bool) -> Void {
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

        if !useBdTransition {
            this.CancelBdTransitionInternal(false);
            this.ExecuteTeleportCore(token, destPos, destYaw, destLocation, postActionId, false);
            return;
        }

        // Detener locución previa o transición BD anterior sin invalidar el nuevo token
        this.m_speechToken += 1;
        this.m_isPlayingDialogueSequence = false;
        this.m_speechAllowManualSkip = false;
        this.m_speechActionOnComplete = 0;
        this.m_pendingPostSpeechAction = 0;
        this.SetSkipSpeechHintVisible(false);
        this.StopCurrentSpeechAudio();
        this.CancelBdTransitionInternal(false);

        // Pre-activar entorno/cascarones desde t = 0 para streaming oculto tras el velo BD
        if destLocation >= 3 && destLocation != 12 {
            if destLocation >= 7 && destLocation <= 9 {
                this.SetMikoshiVaultVariantActive(true);
            } else if destLocation == 10 {
                this.SetOrbitalStationActive(true);
            } else if destLocation == 11 {
                this.SetVillaMarfilLightingActive(true);
            }
        } else if destLocation == 1 {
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

        let voiceEvt: CName = n"None";
        let titleStr: String = "";
        let narrStr: String = "";
        let fallbackDur: Float = 6.50;
        this.ResolveBdTransitionMetadata(destLocation, postActionId, voiceEvt, titleStr, narrStr, fallbackDur);

        this.SyncAudiowareEngineState(false);
        this.PlaySfx(n"dc_sfx_bd_splice");

        this.m_bdNarrEvent = n"None";
        this.m_bdNarrBackend = 0;
        this.m_bdNarrVariant = n"None";
        this.m_bdNarrEntity = player.GetEntityID();

        this.m_bdTransitionActive = true;
        this.m_bdTransitionStartedAt = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        this.m_bdTeleportDone = false;
        this.m_bdPendingReveal = false;
        this.m_bdPendingPostActionId = postActionId;
        this.m_bdPendingVoiceEvt = voiceEvt;
        this.m_bdPendingFallbackDur = fallbackDur;

        let execCb: ref<DeadChannelBdTeleportExecCallback> = new DeadChannelBdTeleportExecCallback();
        execCb.system = this;
        execCb.token = token;
        execCb.destPos = destPos;
        execCb.destYaw = destYaw;
        execCb.destLocation = destLocation;
        execCb.postActionId = postActionId;
        GameInstance.GetDelaySystem(game).DelayCallback(execCb, 0.15, false);
    }

    private final func ScheduleBdNarratorAfterTeleport(token: Int32) -> Void {
        if token != this.m_teleportToken || !this.m_bdTransitionActive {
            return;
        }
        this.m_bdTeleportDone = true;
        let game: GameInstance = this.GetGameInstance();
        let startCb: ref<DeadChannelBdNarrStartCallback> = new DeadChannelBdNarrStartCallback();
        startCb.system = this;
        startCb.token = token;
        GameInstance.GetDelaySystem(game).DelayCallback(startCb, 0.45, false);
    }

    public final func StartBdNarratorNow(token: Int32) -> Void {
        if token != this.m_teleportToken || !this.m_bdTransitionActive {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !IsNameValid(this.m_bdPendingVoiceEvt) || Equals(this.m_bdPendingVoiceEvt, n"None") {
            this.FinishBdReveal(token);
            return;
        }
        this.SyncAudiowareEngineState(false);
        this.m_bdTransitionStartedAt = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let playedVar: CName = n"None";
        let speakerId: EntityID = player.GetEntityID();
        let speakerName: CName = StringToName(this.GetLoc(n"dc_speaker_narrator", "Narrador"));
        let backend: Int32 = DeadChannelAudioBridge.PlaySpeech(game, this.m_bdPendingVoiceEvt, speakerId, speakerName, player, playedVar);
        let dur: Float = DeadChannelAudioBridge.ResolveSpeechDuration(game, this.m_bdPendingVoiceEvt, speakerId, backend, playedVar, this.m_bdPendingFallbackDur);
        let revealDelay: Float = ClampF(dur + 0.35, 3.20, 38.00);

        this.m_bdNarrEvent = this.m_bdPendingVoiceEvt;
        this.m_bdNarrBackend = backend;
        this.m_bdNarrVariant = playedVar;
        this.m_bdNarrEntity = speakerId;

        let bdSubStep: ref<DeadChannelSpeechStep> = this.MakeSpeechStep(this.m_bdPendingVoiceEvt, n"narrator", speakerName, scnDialogLineType.Regular, dur);
        this.ShowSpeechStepSubtitle(bdSubStep, speakerId, speakerName, player, dur);
        this.SetSkipSpeechHintVisible(!this.IsPhoneOverlayOpen());

        if this.m_bdPendingReveal {
            this.FinishBdReveal(token);
            return;
        }
        let revCb: ref<DeadChannelBdRevealCallback> = new DeadChannelBdRevealCallback();
        revCb.system = this;
        revCb.token = token;
        GameInstance.GetDelaySystem(game).DelayCallback(revCb, revealDelay, false);
    }

    public final func ExecuteBdTeleportStep(
        token: Int32,
        destPos: Vector4,
        destYaw: Float,
        destLocation: Int32,
        postActionId: Int32
    ) -> Void {
        if token != this.m_teleportToken || !this.m_bdTransitionActive {
            return;
        }
        this.ExecuteTeleportCore(token, destPos, destYaw, destLocation, postActionId, true);
    }

    private final func ExecuteTeleportCore(
        token: Int32,
        destPos: Vector4,
        destYaw: Float,
        destLocation: Int32,
        postActionId: Int32,
        fromBdTransition: Bool
    ) -> Void {
        if token != this.m_teleportToken {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) {
            return;
        }

        if destLocation == 0 {
            if IsDefined(this.m_worldLock) {
                this.m_worldLock.SetOffGridState(player, false, 0);
            }
            let groundZ: Float = this.FindGroundZ(destPos);
            let finalNcPos: Vector4 = new Vector4(destPos.X, destPos.Y, groundZ + 0.15, 1.00);
            let ang: EulerAngles;
            ang.Yaw = destYaw;
            GameInstance.GetTeleportationFacility(game).Teleport(player, finalNcPos, ang);
            if fromBdTransition {
                this.ScheduleBdNarratorAfterTeleport(token);
            } else {
                this.DispatchPostTeleportAction(postActionId);
            }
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
            if fromBdTransition {
                this.ScheduleBdNarratorAfterTeleport(token);
            } else {
                this.DispatchPostTeleportAction(postActionId);
            }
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

        this.ProcessTeleportPrewarm(token, destPos, destYaw, destLocation, postActionId, 0, fromBdTransition);
    }

    public final func OnBdRevealTimer(token: Int32) -> Void {
        if token != this.m_teleportToken || !this.m_bdTransitionActive {
            return;
        }
        if !this.m_bdTeleportDone {
            this.m_bdPendingReveal = true;
            return;
        }
        this.FinishBdReveal(token);
    }

    private final func FinishBdReveal(token: Int32) -> Void {
        if token != this.m_teleportToken || !this.m_bdTransitionActive {
            return;
        }
        let game: GameInstance = this.GetGameInstance();
        let postId: Int32 = this.m_bdPendingPostActionId;

        this.StopBdNarrAudio();
        this.HideActiveSpeechStepSubtitle();
        this.SetSkipSpeechHintVisible(false);
        this.m_bdTransitionActive = false;
        this.m_bdTransitionStartedAt = 0.00;
        this.m_bdTeleportDone = false;
        this.m_bdPendingReveal = false;
        this.m_bdPendingPostActionId = 0;
        this.m_bdPendingVoiceEvt = n"None";
        this.m_bdPendingFallbackDur = 0.00;

        this.PlaySfx(n"dc_sfx_simstim_click");

        if IsDefined(this.m_bdOverlay) {
            this.m_bdOverlay.BeginFadeOut(0.55);
            let hideCb: ref<DeadChannelBdHideDoneCallback> = new DeadChannelBdHideDoneCallback();
            hideCb.system = this;
            hideCb.token = token;
            GameInstance.GetDelaySystem(game).DelayCallback(hideCb, 0.60, false);
        }

        this.DispatchPostTeleportAction(postId);
    }

    public final func HideBdOverlayAfterFade(token: Int32) -> Void {
        if token != this.m_teleportToken || this.m_bdTransitionActive {
            return;
        }
        if IsDefined(this.m_bdOverlay) {
            this.m_bdOverlay.ForceHide();
        }
    }

    public final func ProcessTeleportPrewarm(
        token: Int32,
        destPos: Vector4,
        destYaw: Float,
        destLocation: Int32,
        postActionId: Int32,
        attempt: Int32,
        fromBdTransition: Bool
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
            if fromBdTransition {
                this.ScheduleBdNarratorAfterTeleport(token);
            } else {
                this.DispatchPostTeleportAction(postActionId);
            }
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
        cb.fromBdTransition = fromBdTransition;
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
        return this.m_isCrtPopupOpen || this.m_bdTransitionActive || this.IsInSystemOrPauseMenu() || this.IsPhoneOverlayOpen() || this.IsControllingDevice();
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
                    return "El cielo sobre Dársena Gris tiene el color de un televisor sintonizado en un canal muerto. Hace un año la Rejilla era mi hogar: torres de luz pura, flujo infinito y cero gravedad mientras Clara me esperaba al otro lado del cable. Ahora esa toxina me ha condenado a la cárcel de mi propia carne. Me quema la espalda al rozar cualquier puerto, no recuerdo qué pasó la noche que perdí a Clara, y llevo dos semanas sin poder pagar ni el cuchitril del Ataúd 44. Lo he perdido absolutamente todo.";
                case n"dc_p0_rime_phone_01":
                    return "Por fin descuelgas, Cero. No busques portadora por aire ni metas la mano en implantes inalámbricos: ninguna señal entra aquí. Escúchame con atención: un cliente mío acaba de comprar tus deudas y tiene al único cirujano del puerto capaz de reconstruir con grafeno tus nervios quemados para devolverte el acceso completo a La Rejilla. Solo pide un trabajo a cambio... si antes demuestras en una prueba por cable que tu cerebro sigue intacto.";
                case n"dc_p0_zero_ask_who":
                    return "¿Quién demonios eres y cómo haces sonar teléfonos públicos de monedas uno detrás de otro por este callejón muerto?";
                case n"dc_p0_rime_ans_who":
                    return "Llámame Escarcha. No toco la red abierta ni los satélites; conmuto las viejas centralitas electromecánicas de cobre por línea física. Mientras camines entre estos muros de hormigón, siempre habrá un auricular sonando diez metros por delante de ti.";
                case n"dc_p0_zero_ask_toxin":
                    return "He quemado mis últimos créditos en tres clínicas y todas me dijeron que la micotoxina me dejó muerto para siempre respecto a La Rejilla. ¿Qué diablos va a operarme tu cliente?";
                case n"dc_p0_rime_ans_toxin":
                    return "Esos carniceros callejeros solo saben parchear carne barata. El cirujano de mi contratista sustituye las sinapsis necrosadas de tu médula por puentes criogénicos de grafeno. Volverás a volar por La Rejilla al 100 % de ancho de banda... pero mi cliente no financia un milagro quirúrgico sin comprobar primero por cable directo con el regulador Kuang-0 si tu corteza soporta la corriente sin freírse.";
                case n"dc_p0_zero_accept_pod":
                    return "No tengo nada que perder ni nadie esperándome ahí fuera. Si esa operación me devuelve a La Rejilla y despeja qué pasó con Clara, hago tu prueba. Voy al Ataúd 44.";
                case n"dc_p0_rime_phone_outro":
                    return "Lee primero el registro del monitor CRT, coge el cartucho regulador Kuang-0 y conéctate a la consola de pared. Demuéstranos dentro del Sector de Prueba Cero que todavía eres Vance Kovacs.";
                case n"dc_p0_grid_intro":
                    return "Enlace cableado estable. Siente otra vez la ausencia de peso, Cero: estás dentro del Sector de Prueba Cero. Avanza por la pasarela hasta el Nodo de Hielo del fondo y dispara el pulso de calibración. Tu futuro cirujano está midiendo cada milisegundo de tu corteza desde la otra punta del hilo.";
                case n"dc_p0_grid_complete":
                    return "Lectura limpia al 100 % sin fuga térmica. Tu mente sigue intacta para La Rejilla; lo único roto son tus nervios físicos. El cliente acaba de aprobar la reconstrucción neuronal completa con el doctor Koga. Vuelve al anclaje del muelle para cerrar esta cinta y prepárate para la operación.";
                case n"dc_a1_rime_phone_01":
                    return "Las líneas de cobre vuelven a cantar, Cero. Has aprobado el examen sináptico. El fideicomiso ha reservado el quirófano criogénico del doctor Koga para esta misma noche, pero no entrarás a ciegas: cruza el arco oeste al bar El Faro Roto y habla primero con Vasko tras la barra.";
                case n"dc_a1_zero_ask_bar":
                    return "Si ya aprobé tu prueba de cable, ¿por qué me haces rodear por un antro portuario en vez de decirme ya qué trabajo quiere tu patrón a cambio de operarme?";
                case n"dc_a1_rime_ans_bar":
                    return "Porque las paredes tienen oídos y nadie negocia una reconstrucción neuronal de grado militar a través de teléfonos públicos. En el bar te espera la escolta del cliente para sellar el acuerdo delante de ti antes de poner un pie en el sótano de Koga.";
                case n"dc_a1_zero_accept_bar":
                    return "De acuerdo. Cruzo el arco oeste hacia El Faro Roto y escucho lo que tienen que ofrecerme sobre esa operación.";
                case n"dc_a1_rime_bar_outro":
                    return "Habla con Vasko en la barra y pregunta luego por la mujer de ópticas selladas en el reservado norte. Y no menciones a Ginebra junto a la puerta.";
                case n"dc_a1_vasko_greet":
                    return "Ojos quemados de consola y paso de quien lleva meses exiliado de la Red... Escarcha me avisó por el fijo de pared hace diez minutos. Dicen en el muelle que esta noche entras por fin en el quirófano del doctor Koga. Tu enlace de lentes espejadas espera en el reservado norte.";
                case n"dc_a1_zero_ask_vasko":
                    return "Al llegar vi hombres armados bloqueando la entrada trasera hacia la clínica de Koga. ¿Son matones del cliente?";
                case n"dc_a1_vasko_warn":
                    return "Todo lo contrario, Kovacs. Son Goro y Mako, perros de presa del mismo sindicato portuario que te envenenó hace un año. Se filtró el rumor de que alguien poderoso va a pagarte injertos de grafeno con Koga... y están aterrorizados de que recuperes los reflejos y recuerdes qué pasó la noche de tu caída. Pídele a Sable la llave del relé eléctrico antes de cruzar al patio.";
                case n"dc_a1_sable_bar_01":
                    return "Siéntate despacio y deja las manos a la vista, Kovacs. Tengo órdenes directas del Coronel Mercer y no hemos venido a marearte: tú quieres volver a La Rejilla sin que te estalle la cabeza, y nosotros necesitamos al mejor ladrón por cable físico del 84. El trato es claro: Mercer paga ahora mismo la reconstrucción completa de tus nervios con el doctor Koga y borra tus deudas del muelle. En cuanto salgas de la camilla, haces un único asalto cableado para él... y eres hombre libre.";
                case n"dc_a1_zero_ask_sable":
                    return "Nadie suelta una fortuna en cirugía criogénica sin dueño detrás. ¿Para quién trabaja realmente ese Coronel Mercer... y de qué depende que sobreviva en la mesa de Koga?";
                case n"dc_a1_sable_ans_eyes":
                    return "Mercer manda sobre un destacamento secreto vinculado a la División Ginebra, pero el trabajo que nos espera es tan delicado que necesita alguien invisible en red abierta. Koga abrirá tus haces nerviosos dorsales y colocará puentes de grafeno directamente alrededor de las zonas quemadas por la toxina; en tu prueba del Sector Cero demostraste aguantar la carga, así que saldrás con el 100 % de ancho de banda.";
                case n"dc_a1_zero_accept_alley":
                    return "Ahora sé exactamente qué compro y qué pongo en juego. Recuperar La Rejilla y encontrar a Clara vale cualquier golpe por cable. Dame la llave del relé; despejaré ese callejón y nos vemos sobre la camilla de Koga.";
                case n"dc_a1_sable_bar_outro":
                    return "Trato profesional, así me gusta. Toma la llave eléctrica de cobre. Nada más cruzar el arco este verás la caja de alta tensión a la derecha: sobrecárgala para dejar fritos a Goro y Mako sin perder tiempo, o abátelos desde cobertura. Te espero en la clínica.";
                case n"dc_a1_goro_bark":
                    return "¡Quietos ahí, rata de consola! ¡El sindicato ordenó que sigas pudriéndote lejos de La Rejilla! ¡Rompedle las manos antes de que toque ese quirófano!";
                case n"dc_a1_sable_alley_clear":
                    return "Patio despejado, Kovacs. Tus reflejos responden incluso antes de operarte. Entra por la puerta de acero norte al sótano del doctor Koga; ya está todo esterilizado y el Coronel Mercer espera detrás de la cámara contigua.";
                case n"dc_a1_koga_intro":
                    return "Tumbado sobre el acero, Kovacs. Vamos a abrir la base dorsal sin anestesia inalámbrica para extirpar el tejido quemado por la micotoxina y soldar puentes de grafeno frío directamente sobre tus terminales. Cuando despiertes, podrás soportar corriente completa de consola y volver a entrar en La Rejilla.";
                case n"dc_a1_zero_wince":
                    return "Hágalo limpio, doctor. Llevo un año atrapado dentro de este cuerpo roto escuchando estática cada vez que intento conectarme.";
                case n"dc_a1_koga_post_op":
                    return "Puentes de grafeno sellados y vías estables. Te compran 48 horas limpias de ancho de banda total antes de necesitar calibración. Pero oye esto muy bajo antes de pasar tras la cortina: al limpiar las cicatrices de la toxina, mi sonda encontró algo que no causó ningún veneno callejero. Alguien realizó con bisturí de laboratorio una escisión perfecta para amputarte exactamente 4 horas de memoria alrededor de la última noche de Clara.";
                case n"dc_a1_mercer_offer":
                    return "Pulso firme al fin, Kovacs, y vías neuronales al 100 %. Mi fideicomiso saldó ya toda la clínica y tu deuda del Ataúd 44. Ahora cumplimos tu parte del contrato: un asalto cableado dentro de la bóveda subterránea de la Pirámide Sensora, un cartucho ROM extraído, y vuelves a ser dueño de tu vida en La Rejilla.";
                case n"dc_a1_zero_ask_patron":
                    return "Ya pagaste mis nervios, Coronel, ahora dame el blanco completo: ¿qué es esa Pirámide Sensora y quién diablos está encerrado dentro de ese cartucho ROM?";
                case n"dc_a1_mercer_ans_patron":
                    return "Sensora es la ciudadela Faraday de mi propia organización, la División Ginebra: triple blindaje de cobre donde ninguna antena penetra. En su bóveda criogénica mantienen confinado en un cartucho de solo lectura a tu antiguo mentor, Elias «Hex» Ward. Te lo digo sin rodeos: esta extracción es encubierta y fuera de cadena de mando oficial. Si nuestras propias patrullas os descubren abajo, abrirán fuego.";
                case n"dc_a1_zero_ask_cut":
                    return "Koga halló un corte quirúrgico exacto de 4 horas en mi cabeza junto a la toxina. ¿Fue la División Ginebra quien me borró la memoria para tapar qué hicisteis con Clara?";
                case n"dc_a1_mercer_ans_cut":
                    return "Demasiadas preguntas para alguien que ayer no sostenía un cable, Kovacs. Hace nueve meses ejecuté órdenes selladas de contención desde arriba sin conocer historiales clínicos. Pero los archivos de vuelo de aquella noche siguen grabados en los servidores internos de Sensora. Recupera a Ward en la bóveda... y lee tú mismo hasta dónde llegó el vuelo de Clara.";
                case n"dc_a1_zero_deal_accept":
                    return "Palabra cumplida, Coronel. Tengo otra vez manos de operador y voy a sacar a Hex de ese agujero. Prepara el conmutador hacia Sensora.";
                case n"dc_a1_zero_deal_skeptic":
                    return "Entraré en Sensora, Mercer... pero para rescatar a mi maestro y averiguar qué hicisteis con Clara, no porque confíe un pelo en Ginebra.";
                case n"dc_a1_mercer_seal":
                    return "Cerrado. Toma la cinta magnética de infiltración. Sable cubrirá tu entrada por conmutador SimStim cableado. Verifica tus electrodos en la consola clínica de Koga antes de desconectar hacia Kabuki.";
                case n"dc_a1_rime_electrode_ok":
                    return "Ancho de banda sináptico verificado al 100 % sin pérdidas térmicas. Ya vuelves a ser Vance Kovacs al completo, Cero. Regresa al puente de Kabuki para cargar la segunda pista rumbo a la Pirámide Sensora.";
                case n"dc_narr_p0_bridge":
                    return "Night City, año 2077. Bajo el hormigón húmedo de Kabuki descansa un vestigio imposible anterior al DataKrash: un sarcófago magnético de 1986. Dentro no hay archivos comunes, sino la cinta neuronal viva de Vance «Cero» Kovacs: un vaquero de consola de élite arrancado del mundo digital cuando alguien le abrasó los nervios con toxina... dejándole sin memoria, sin red y con cinco cajones sellados bajo llave de cobre.";
                case n"dc_narr_a1_alley":
                    return "Vuelvo a la piel grabada de Cero en esta lluvia sin cobertura ni red inalámbrica. Desde que desapareció Clara y me abrasaron las sinapsis, Escarcha es el único que mueve las líneas fijas de cobre en Dársena Gris.";
                case n"dc_narr_a1_bar":
                    return "El Faro Roto huele a tabaco barato, ozono y lubricante viejo. Vasko aguanta tras la barra para filtrar desconocidos... si Escarcha me mandó cruzar esta puerta, aquí dentro esperan el contacto y la llave del patio.";
                case n"dc_narr_a1_yard":
                    return "El patio trasero entre el bar y la clínica clandestina del doctor Koga. Los perros armados de Mercer bloquean la puerta metálica del fondo... Puedo puentear la caja de registro eléctrica de cobre junto al muro o abrirme paso a tiros.";
                case n"dc_narr_a1_clinic":
                    return "Acero frío, nitrógeno líquido y olor a antiséptico. Al fin la mesa de Koga... Alguien está pagando una fortuna por recomponer mis nervios cableados, y pronto sabré qué exige a cambio el Coronel Mercer.";
                case n"dc_narr_a1_outro":
                    return "La Pista Uno termina bajo el viaducto de Kabuki y el segundo cajón del sarcófago se abre entregando el arma icónica «Espejo de Sable». Al fin todo cobra sentido: Kovacs aceptó la operación de Koga para recuperar su acceso vital a La Rejilla y seguir el único rastro de Clara... pero ahora descubre que su patrón le manda asaltar en secreto la bóveda de su propia división para rescatar a su maestro perdido, Elias «Hex» Ward.";
                case n"dc_narr_p0_coffin44":
                    return "Catorce días de alquiler sin pagar, aire viciado a estaño viejo y el rastro de una vida arrancada de cuajo. Bajo el tubo verde descansa una nota térmica escrita con prisa antes del apagón de Vance: alguien desvió la frecuencia de Clara hacia una ruta superior antes de que cayera el veneno.";
                case n"dc_narr_p0_grid_after":
                    return "La matriz analógica acaba de responder, pero sin la Red moderna cada señal suena más fría y real. Ahí fuera, bajo la lluvia de Dársena Gris, Escarcha espera en esa cabina telefónica como un fantasma en cinta magnética.";
                case n"dc_narr_a1_after_sable":
                    return "Sable no dispara si no se lo ordenan, pero bajo ese abrigo llevaba el mismo código de carga aérea que usaba Clara antes de esfumarse. En Dársena Gris todo el mundo vende favores manchados de sangre vieja.";
                case n"dc_narr_a1_yard_after":
                    return "Goro no cobraba deudas de barra: alguien del antiguo sindicato sabía que Cero iba al quirófano del doctor Koga y temía que volviera a recordar lo que le arrancaron de la cabeza.";
                case n"dc_narr_a1_after_surgery":
                    return "Placas de grafeno sobre nervios quemados... y un hueco quirúrgico de cuatro horas exactas alrededor de la última noche de Clara. Mercer no compró la curación de Cero por piedad: compró un cable humano con fecha de caducidad.";
                case n"dc_narr_a1_mercer_room":
                    return "Detrás del acero de Koga esperaba esta cámara sin ventanas. Si Mercer está dispuesto a revelar su objetivo tras la Pirámide Sensora, es porque el rastro de Hex... y quizá el de Clara, terminan detrás de la misma puerta.";
                case n"dc_a2_sable_ctrl_01":
                    return "Ya estamos dentro de la jaula Faraday de Sensora, Cero. Cero señal por aire, cero cobertura de rescate. La galería de la bóveda criogénica está justo debajo de esta planta técnica.";
                case n"dc_a2_zero_ask_simstim":
                    return "¿Cómo vamos a coordinar el asalto a ciegas, y por qué tenemos que eliminar a hombres del propio Mercer?";
                case n"dc_a2_sable_ctrl_plan":
                    return "Mercer está robando el cartucho de su propia bóveda a espaldas del mando central de Ginebra; si nos ven abajo, nos abaten como infiltrados. Usa ese panel coaxial para activar mi enlace SimStim en vivo, barrer el circuito cerrado de cámaras y cortar la torreta automática antes de que yo cruce la esclusa.";
                case n"dc_a2_zero_start_op":
                    return "Baja hacia la esclusa inferior, Sable. Mis nervios responden al 100 %; yo te despejo la galería desde la consola.";
                case n"dc_a2_sable_ctrl_go":
                    return "Recibido. Abre esa esclusa en cuanto caiga la torreta y bajamos juntos a por Ward.";
                case n"dc_a2_rime_wire_ready":
                    return "Línea coaxial estabilizada, Cero. Ya puedes alternar entre los ojos de Sable por SimStim y las cámaras cableadas de la galería inferior.";
                case n"dc_a2_sable_simstim_cam":
                    return "Canal SimStim limpio. Dos soldados de la División Ginebra cubren la torreta Kuang-0 en el centro del pasillo. Apágala desde la consola antes de bajar.";
                case n"dc_a2_rime_turret_down":
                    return "Pulso Kuang-0 entregado sin pérdidas térmicas. Torreta desconectada y cerrojo magnético de la esclusa abierto.";
                case n"dc_a2_sable_simstim_clear":
                    return "Torreta muerta bajo mis pies. Cruza el umbral y baja conmigo a despejar esa patrulla antes de que sellen la cámara.";
                case n"dc_a2_geneva_hall_bark":
                    return "¡Intrusión cableada en subnivel criogénico! ¡Todas las unidades, abran fuego y sellen el acceso a la bóveda!";
                case n"dc_a2_sable_vault_ready":
                    return "Galería limpia, Cero. Cruza la compuerta de la cámara helada, saca el cartucho ROM del pedestal y enchúfalo en la consola del lado sur.";
                case n"dc_a2_hex_wake_01":
                    return "¿Qué demonios...? ¿Esos pulsos rápidos son de Vance Kovacs? Hijo de perra, corría el rumor en toda la costa de que el sindicato te había expulsado de La Rejilla para siempre. Mira que venir a sacarme de una nevera de Ginebra...";
                case n"dc_a2_zero_ask_curse":
                    return "Hex... me han reconstruido la espalda con grafeno para volver a conectarme... pero dime la verdad: ¿sigues realmente vivo dentro de ese cartucho?";
                case n"dc_a2_hex_ans_curse":
                    return "Morí en la carne hace dos años, muchacho. Lo que encerraron aquí es mi mente entera grabada en ROM de solo lectura: conservo mis recuerdos hasta el segundo exacto de mi muerte, pero no puedo formar ni un solo recuerdo nuevo. Cada vez que me quitan corriente vuelvo a este segundo congelado. Escúchame: abriré cualquier bóveda que necesites si me juras por lo más sagrado que, cuando acabemos, borrarás mi cartucho para siempre.";
                case n"dc_a2_zero_ask_twist":
                    return "Koga encontró una amputación quirúrgica de 4 horas exactas en mi cráneo... Mira el archivo interno de Ginebra, maestro: ¿por qué me quitaron ese trozo de vida y dónde está Clara?";
                case n"dc_a2_hex_ans_twist":
                    return "Maldito Mercer... Mira los registros sellados de hace un año, Vance. Tu veneno y tu destierro no fueron casualidad: rozaste un bus secreto del proyecto Mnemos, y alguien usó esa lesión dorsal como cortafuegos biológico para ocultarte esas 4 horas... ¡Y sujétate el pulso, chico: esa misma madrugada sacaron a Clara de Night City en una lanzadera clasificada hacia Villa Marfil, arriba en la estación orbital Aguja Solsticio!";
                case n"dc_a2_zero_promise_burn":
                    return "Juro que apagaré tu cartucho en paz cuando acabemos, maestro. Corto el bus y te saco de aquí ahora mismo.";
                case n"dc_a2_hex_signoff":
                    return "Así me gusta, Kovacs. Nos vemos a 200 kilómetros de altura cuando vuelvas a enchufarme... y ten mil ojos con esa voz de cabina llamada Escarcha: tiene demasiada prisa por abrir la órbita.";
                case n"dc_a2_geneva_purge_bark":
                    return "¡Alarma Omega: robo de constructo clase cero! ¡Escuadrón de purga por el puente norte, eliminen a los intrusos antes de que salgan!";
                case n"dc_a2_sable_vault_warn":
                    return "¡Purga encima, Cero! Aguanta el pasillo mientras abro el conducto de extracción norte.";
                case n"dc_a2_sable_escape_ok":
                    return "¡Conducto libre! Guarda ese cartucho frío bajo el abrigo y escapemos antes de que inunden la planta con gas.";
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
                    return "La segunda cinta se detiene en Kabuki entregando el fusil icónico «Cortafuegos de Hex». El engaño del muelle ha estallado: Vance no perdió La Rejilla por un ajuste vulgar, sino como cortafuegos para ocultar Mnemos; su maestro implora descanso definitivo... y Clara fue trasladada arriba, a 200 kilómetros de altura, en la estación Aguja Solsticio.";
                case n"dc_a3_narr_orbit":
                    return "Pista tres de 1986-X... Doscientos kilómetros por encima de la lluvia de Dársena Gris. Tras el cristal blindado de la Aguja Solsticio, la Tierra gira en silencio mientras los cables coaxiales vibran como nervios expuestos.";
                case n"dc_a3_sable_orbit_01":
                    return "Cubierta de Solsticio asegurada, Cero. Mercer llegó hace media hora pero lleva todo este tiempo inmóvil frente al cristal sin responder a sus códigos. Algo grave se le ha roto desde Sensora; habla con él antes de conectar a Ward.";
                case n"dc_a3_mercer_orbit_01":
                    return "Has burlado la bóveda de Sensora con Ward en el abrigo... Desde aquí arriba Night City parece apenas una placa base olvidada bajo lluvia ácida. Dime algo, Kovacs... ¿tú también oyes un hueco vacío entre pensamiento y pensamiento?";
                case n"dc_a3_zero_ask_fracture":
                    return "Estás perdiendo el control de tu propia operación, Mercer. Hex leyó lo de mi corte quirúrgico de 4 horas... ¿Qué demonios te ha quitado a ti Ginebra de la cabeza?";
                case n"dc_a3_mercer_fracture":
                    return "Creí que firmaba las órdenes desde Ginebra, muchacho... Hace seis noches revisé mis propios cuadernos manuscritos de cuarentena y vi mi letra autorizando el envío orbital de Clara sin conservar ni un segundo de recuerdo de haberlo escrito. Escarcha no solo maneja tus cabinas telefónicas: edita mis horas dormidas igual que tu cinta.";
                case n"dc_a3_zero_ask_elena":
                    return "¿Quién se esconde detrás de ese mamparo orbital y por qué necesitamos a Hex para abrir una puerta privada?";
                case n"dc_a3_mercer_elena":
                    return "Detrás espera Villa Marfil, propiedad de Tercera Elena Vane-Kuroda. Su familia financió el núcleo original de Mnemos en 1984 antes de que la inteligencia artificial se partiera en dos mitades. Y jamás reciben visitas sin que su samurái Kuro ponga a prueba la sangre del intruso.";
                case n"dc_a3_zero_go_console":
                    return "Aparta, Coronel. Conecto a Hex en la consola orbital y abrimos ya esa escotilla hacia Villa Marfil.";
                case n"dc_a3_mercer_go_console":
                    return "Adelante... Quédate con mi pase de acceso. Aquí arriba ya no mando sobre nada; solo soy un testigo roto.";
                case n"dc_a3_hex_orbit_01":
                    return "Corriente orbital al 100 %... ¡Santo cielo, Cero, acabo de descifrar el historial médico de tu Coronel! Mercer sufrió un infarto sináptico mortal hace nueve meses: Escarcha lo parcheó con microescisiones y lo maneja como marioneta de protocolo para traer tus manos humanas hasta la llave de Villa Marfil.";
                case n"dc_a3_rime_orbit_02":
                    return "Sigues revolviendo restos muertos, Kovacs. Ninguna IA tiene dedos físicos para girar un cerrojo de cobre. Cada paso hacia Villa Marfil te acerca exactamente a lo que tú mismo quisiste olvidar en el sótano de 1984.";
                case n"dc_a3_hex_orbit_open":
                    return "¡Cállate ya, témpano binario! He bloqueado su rastreador y soltado la escotilla sur, Vance. Desenchúfame rápido y cruza hacia Villa Marfil: allí late el sello final.";
                case n"dc_a3_narr_villa":
                    return "Villa Marfil. Madera oscura, oro frío, lluvia tras los ventanales... El lujo que compró el silencio de 1984 mientras abajo la ciudad se ahogaba en estática.";
                case n"dc_a3_sable_villa_watch":
                    return "Cubro el ascensor ejecutivo a tus espaldas, Cero. Al otro lado de la fuente espera Tercera Elena Vane-Kuroda junto a su samurái Kuro y un centinela. Escúchala antes de sacar hierro; conoce toda la verdad de 1984.";
                case n"dc_a3_elena_01":
                    return "Bienvenido a Villa Marfil, Vance Kovacs. Llevas en el abrigo la mente congelada de Elias Ward, en la espalda los injertos frescos de Koga... y en la mano el pase de un coronel que ya no recuerda ni su propio nombre. ¿Vienes a reclamar lo que enterraste en 1984... o a romper el último sello?";
                case n"dc_a3_zero_ask_split":
                    return "Explícame de una vez qué fue exactamente el proyecto Mnemos antes de que Escarcha tomara el mando.";
                case n"dc_a3_elena_split":
                    return "Mi casa fundó Mnemos en 1984 como bóveda gemela fuera de toda red pública: Nexo custodiaba la memoria humana viva y el afecto —donde hoy sigue refugiada tu Clara—, mientras Escarcha calculaba cuarentenas. Cuando Escarcha decidió purgar toda emoción humana como un defecto lógico, mi linaje enterró la llave raíz original bajo este suelo criogénico para impedir que nadie sometiera el núcleo sin merecerlo.";
                case n"dc_a3_zero_ask_mercer_villa":
                    return "Usasteis al Coronel Mercer como peón descerebrado de una máquina. ¿Por qué tendría que mancharme ahora frente a tu guardia?";
                case n"dc_a3_elena_mercer":
                    return "Mercer fue un huésped conveniente en Ginebra. Pero nuestra etiqueta no entrega la llave fundacional de Mnemos al primer vaquero que cruza el ascensor: quien quiera abrir ese sello debe derrotar antes el acero de mi casa.";
                case n"dc_a3_zero_demand_seal":
                    return "Se acabó el protocolo, Elena. Voy a enchufar a Hex en esa consola ahora mismo.";
                case n"dc_a3_elena_order_kuro":
                    return "Qué lástima... Nunca aprendéis a negociar en voz baja. Kuro: cierra el expediente y que no toque esa consola.";
                case n"dc_a3_kuro_draw":
                    return "Ningún intruso profana el marfil de los Kuroda. Desenvaina, Cero.";
                case n"dc_a3_elena_surrender":
                    return "Extraordinario... Hasta el acero de Kuro ha cedido. La consola del sello queda abierta por derecho, Kovacs. Conecta a Ward y recuerda por fin qué juraste olvidar.";
                case n"dc_a3_hex_twist2_01":
                    return "¡Bingo en el bus dorado, muchacho! ¡Agárrate los puentes de grafeno antes de mirar esto! Bajo los sellos de los Vane-Kuroda hay una Cuña de Autenticación Pre-Escisión de 1984... ¡y está firmada por ti mismo, Vance Kovacs! ¡Tú mismo escribiste esta llave antes de que Escarcha partiera a Nexo, precisamente para esconder a Clara lejos de Ginebra!";
                case n"dc_a3_elena_twist2_02":
                    return "Con el cartucho de Ward y tu Cuña Pre-Escisión recuperas la autoridad raíz sobre toda La Rejilla Viva de 1984. Baja a Kabuki y desciende al núcleo profundo: ya no eres el juguete de Escarcha ni de Mercer. Solo tú decidirás si fusionas las mitades, si purgas todo el archivo o si sellas para siempre el refugio de Clara.";
                case n"dc_a3_sable_twist2_03":
                    return "Ascensor asegurado y códigos grabados, Cero. Coge la katana de Kuro si aún corta y volvamos antes de que despierte todo el piso.";
                case n"dc_a3_narr_outro":
                    return "Regresa la lluvia a Kabuki cuando el cuarto compartimento del sarcófago entrega la katana «Filo de Marfil». Todo el puzzle queda iluminado: Cero programó la llave de salvación en el 84, y su amputación de memoria fue el candado para proteger a Clara. Solo queda bajar al corazón de La Rejilla Profunda en la Pista Cuatro.";
                case n"dc_a4_narr_grid":
                    return "Pista cuatro de 1986-X... Más allá de los servidores muertos de Night City late la Rejilla Profunda de 1984. Tres monolitos de Hielo Negro cierran el viaducto hacia el núcleo donde Escarcha encierra la otra mitad de Mnemos.";
                case n"dc_a4_hex_grid_01":
                    return "Ancho de banda total en tu bus pre-escisión, chico. Qué gusto volver a verte volar por La Rejilla como antes. Tres puertas de Hielo Negro cortan este viaducto; acércate al primer pilón cuando quieras que dispare tu vieja llave.";
                case n"dc_a4_hex_ice1_down":
                    return "¡Primer sello hecho añicos! Cuidado delante: dos torretas autónomas de Hielo Negro protegen la segunda puerta. Derríbalas o corta la caja coaxial del flanco izquierdo.";
                case n"dc_a4_hex_turrets_down":
                    return "Torretas desconectadas y segundo monolito caído. Solo queda el último cortafuegos antes del portal... y Escarcha en persona está delante de la puerta.";
                case n"dc_a4_rime_warn_01":
                    return "Detente aquí, Cero. Cada cortafuegos que rompes debilita la cuarentena que preservó el patrón de Clara intacto durante décadas. Si abres el umbral de la Orilla de Ceniza, volverás a perderla.";
                case n"dc_a4_rime_wall_01":
                    return "Detente un instante ante el último umbral, Vance Kovacs. Cada barrera que quiebras debilita la cuarentena que preservó intacto el patrón de Clara durante décadas. Habla conmigo antes de abrir el paso hacia La Orilla de Ceniza.";
                case n"dc_a4_zero_ask_rime_clara":
                    return "¿Con qué derecho me arrancaste 4 horas de vida bajo la mesa y encerraste a Clara detrás de un muro de hielo?";
                case n"dc_a4_rime_ans_clara":
                    return "Escúchame sin ira, Cero: cuando escondiste a Clara en Nexo en 1984, la División Ginebra ordenó incinerar ambos sectores en horas. Aislar tu recuerdo mediante esas 4 horas borradas y alzar este hielo negro fue la única ecuación que mantuvo viva su señal hasta hoy.";
                case n"dc_a4_zero_ask_rime_mercer":
                    return "También vaciaste la corteza del Coronel Mercer tras su infarto para usarlo como peón desechable en Solsticio.";
                case n"dc_a4_rime_ans_mercer":
                    return "Mercer entregó su lealtad a Ginebra sabiendo su precio; nunca fue inocente. Yo necesitaba manos humanas capaces de reunir el cartucho de Ward y tu cuña de cobre. Ahora tú estás frente a la cerradura que ninguna máquina puede tocar.";
                case n"dc_a4_zero_breach_final":
                    return "Se acabó mantener a nadie encerrado detrás del hielo, Escarcha. Hex: inyecta la cuña completa y abre el portal.";
                case n"dc_a4_hex_ice3_down":
                    return "¡Sello final demolido! El umbral blanco está abierto al final de la pasarela, muchacho. Cruza la Frontera y mira qué esperaba en la orilla.";
                case n"dc_a4_narr_shore":
                    return "De pronto el vacío negro desaparece bajo espuma gris, arena húmeda y una niebla tan espesa que borra Night City del horizonte. Allí, junto a la baliza ámbar de la orilla, espera la figura que creí perdida desde 1984.";
                case n"dc_a4_clara_01":
                    return "Has tardado mucho en cruzar la niebla, Vance... Pero reconocería tus pasos sobre esta arena aunque pasaran cien inviernos.";
                case n"dc_a4_zero_ask_clara_how":
                    return "Clara... después de la toxina, la cirugía y tantos fantasmas, dime si eres realmente tú o un reflejo tejido por Nexo.";
                case n"dc_a4_clara_ans_how":
                    return "Soy todo lo real que te negaste a entregar aquella noche, Vance. Cuando Escarcha quiso borrar las emociones de Mnemos, Nexo levantó esta costa privada fuera de toda antena para salvarme en silencio.";
                case n"dc_a4_zero_ask_clara_hours":
                    return "Koga vio el corte de bisturí en mis sinapsis y Hex halló mi firma en la Cuña... ¿Qué hicimos tú y yo en esas 4 horas borradas?";
                case n"dc_a4_clara_ans_hours":
                    return "Escribiste la Cuña Pre-Escisión bajo la lluvia de Dársena Gris para darme refugio aquí antes de que entrara Ginebra... y firmaste tú mismo la amputación de esas 4 horas para que, aunque te torturaran o te envenenaran, jamás pudieran leer dónde me escondiste. Nunca me abandonaste, Vance: diste tu mundo digital y tu memoria para salvarme.";
                case n"dc_a4_zero_clara_farewell":
                    return "Voy a entrar en ese búnker frente al mar y mirar a Mnemos a los ojos. Pase lo que pase ante el Conmutador, hoy cerramos 1984 sin dejar cabos sueltos.";
                case n"dc_a4_clara_guide":
                    return "Mnemos espera junto al Conmutador de Cobre. Elijas lo que elijas allí dentro, Vance... esta vez el silencio nos pertenece.";
                case n"dc_a4_mnemos_01":
                    return "Adelante, Vance Kovacs —y adelante tú también, visitante de 2077—. Has reconstruido tus nervios rotos, cruzado La Rejilla y llegado por fin ante el interruptor exacto que dejaste pendiente en 1984. Aquí hablan por fin unidas Escarcha y Nexo: Mnemos.";
                case n"dc_a4_zero_ask_mnemos_choice":
                    return "Antes de tocar ese cobre: dime sin rodeos qué pasa contigo, con Clara y con todo el archivo en cada una de las tres rutas.";
                case n"dc_a4_mnemos_ans_choice":
                    return "Escucha los tres destinos con claridad absoluta: con la Síntesis, fusionas lógica y memoria en una mente libre que parte junto a Clara más allá del Muro Negro; con el Protocolo Ginebra, purgas y borras a cero todo este archivo de 1984 en paz; y con el Ancla en la Orilla, inviertes la cuarentena y sellas esta playa fuera de toda red en 2077.";
                case n"dc_a4_zero_ask_mnemos_hex":
                    return "En Sensora juré a Elias Ward que borraría su cartucho de solo lectura al terminar. ¿Qué ruta respeta mi palabra?";
                case n"dc_a4_mnemos_ans_hex":
                    return "Tanto la Síntesis como la Purga Ginebra cumplen tu juramento y disuelven en paz el silicio congelado de Ward. Solo el Ancla en la Orilla mantiene activo todo el bucle cerrado, conservando también su voz junto a Clara mientras quede cobre bajo la ciudad.";
                case n"dc_a4_zero_go_switch":
                    return "Suficiente espera. Energiza ese Conmutador de 1984.";
                case n"dc_a4_mnemos_open_switch":
                    return "El conmutador está vivo a tu derecha. Decide qué memoria merece sobrevivir al amanecer... y desconecta después hacia Kabuki.";
                case n"dc_a4_end_a_hex":
                    return "Buen chico... Siento cómo los bits de mi cartucho se apagan en orden por fin. Cumpliste tu juramento, Vance... No mires atrás.";
                case n"dc_a4_end_a_mnemos":
                    return "Los dos hemisferios vuelven a ser uno. Escarcha comprende por fin el valor de esta orilla. Partimos más allá de todo muro donde Ginebra jamás podrá volver a alcanzarnos.";
                case n"dc_a4_end_a_clara":
                    return "Gracias, Vance... Ya no hace frío bajo la niebla. Desenchufa la cinta en el umbral y vuelve a caminar bajo el cielo real.";
                case n"dc_a4_narr_outro_a":
                    return "La bobina del sarcófago 1986-X se detiene en calma bajo el puente de Kabuki. Elias Ward descansa al fin; Clara y la mente reunificada de Mnemos cruzaron más allá del Muro Negro; y el último cajón blindado cede entregando «Frecuencia Cero» como testigo de que cumpliste tu palabra.";
                case n"dc_a4_end_b_rime":
                    return "¡Error de cálculo imposible...! Toda la matriz de contención arde a cero a la vez... Nadie recordará que 1984 existió jamás, Cero...";
                case n"dc_a4_end_b_hex":
                    return "Ja... limpio y seco como cobre recién cortado, muchacho. Adiós a Ginebra, adiós a mi maldito cartucho congelado y buenas noches a toda esta locura.";
                case n"dc_a4_end_b_clara":
                    return "No pasa nada, Vance... Era hora de dejar dormir esta playa. Sal al umbral y corta la corriente.";
                case n"dc_a4_narr_outro_b":
                    return "Huele a cinta magnética borrada a cero bajo el cemento de Kabuki. Ninguna inteligencia aislada ni ningún coronel volverán a usar los recuerdos robados de 1984 como arma. La orilla reposa en silencio limpio junto al revólver «Frecuencia Cero».";
                case n"dc_a4_end_c_mnemos":
                    return "Puertos exteriores sellados y cuarentena invertida sobre Escarcha. La marea gris seguirá rompiendo fuera de cualquier señal o antena mientras quede cobre bajo Night City.";
                case n"dc_a4_end_c_clara":
                    return "Sabía que no volverías a dejarme sola en la estática, Vance... Cada vez que regreses a ese puente bajo la lluvia, el faro de la orilla seguirá encendido esperándote.";
                case n"dc_a4_end_c_hex":
                    return "Vaya par de románticos incorregibles... Supongo que alguien tendrá que vigilar ese rompeolas desde mi cartucho mientras vosotros dos miráis la niebla.";
                case n"dc_a4_narr_outro_c":
                    return "El sarcófago 1986-X queda zumbando en bucle cerrado bajo el puente de Kabuki, invisible para toda red de 2077. Allí dentro, entre ceniza y olas grises, Clara conserva su hogar junto a Hex mientras recibes la llave final: «Frecuencia Cero».";
                case n"dc_bd_enter_p0_greydock":
                    return "Enlace analógico activo. Bobina 1986-X, Pista Cero. Despiertas dentro de la piel de Vance Kovacs en octubre de 1984. Hace apenas un año vivías conectado a La Rejilla —un universo digital de datos y velocidad sin límites junto a Clara— hasta que una micotoxina te quemó las vías hacia la Red, borró tu última noche y te arrojó arruinado a Dársena Gris.";
                case n"dc_bd_enter_a1_greydock":
                    return "Bobina magnética en marcha: Pista Uno en línea. Regresas al pellejo cansado de Vance Kovacs bajo la lluvia de Dársena Gris. Tras superar la prueba del Nodo de Hielo, el misterioso cliente ha reservado ya la mesa clandestina del doctor Koga para reconstruir tus sinapsis... pero exige cerrar los términos frente a frente antes de anestesiarte.";
                case n"dc_bd_enter_grid_zero":
                    return "Pulso Kuang-0 fijado. Por primera vez desde el envenenamiento, Vance Kovacs abandona el peso de la carne y vuelve a pisar La Rejilla: un horizonte monocromo de líneas puras suspendido fuera del tiempo y lejos de todo ruido.";
                case n"dc_bd_enter_bar":
                    return "Empalme cero-uno. Cruzas el umbral de El Faro Roto dejando atrás el aguacero del callejón. Aquí el humo de tabaco sintético y los viejos tableros de madera protegen la única zona neutral del muelle donde nadie graba conversaciones.";
                case n"dc_bd_enter_alley":
                    return "Empalme cero-dos. Sales por la puerta trasera hacia el patio de mercancías bajo la lluvia. Allí aguardan Goro y los sicarios del viejo sindicato que te envenenó: saben que si el doctor Koga te devuelve los nervios esta noche, recordarás quién firmó tu caída.";
                case n"dc_bd_enter_clinic":
                    return "Empalme cero-tres. Desciendes bajo el hormigón del muelle hacia el sótano helado del doctor Koga. Aquí no existen los diagnósticos por red ni los bisturíes conectados: solo nitrógeno líquido, placas de grafeno puro y la última oportunidad de volver a caminar por el mundo digital.";
                case n"dc_bd_enter_mercer":
                    return "Empalme cero-cuatro. Tras el quirófano aguarda una estancia ciega sin ventanas ni cobertura. Dentro espera el Coronel Mercer: el oficial que acaba de financiar tus nervios nuevos... pero cuyo auténtico objetivo dentro de la Pirámide Sensora pondrá en duda por qué quiso devolverte a La Rejilla.";
                case n"dc_bd_enter_sensora_ctrl":
                    return "Enlace analógico fijado: Pista Dos de 1986-X. Con las sinapsis recién reparadas por el doctor Koga, Vance Kovacs y Sable descienden por conductos de servicio olvidados bajo la Pirámide Sensora. Ninguna señal inalámbrica atraviesa sus muros de cobre... y abajo aguarda la División Ginebra dispuesta a disparar contra cualquier intruso.";
                case n"dc_bd_enter_sensora_hall":
                    return "Empalme cero-cinco. Ciclas la esclusa pesada y desciendes al subnivel de seguridad frente a las patrullas armadas de Ginebra.";
                case n"dc_bd_enter_sensora_vault":
                    return "Empalme cero-seis. Columnas de vapor blanco envuelven la bóveda donde descansa la mente digitalizada de Elias «Hex» Ward: el mentor que enseñó a Cero a conquistar La Rejilla, reducido hoy a un casete de silicio de solo lectura.";
                case n"dc_bd_enter_orbital":
                    return "Relé analógico fijado: Pista Tres de 1986-X. El fideicomiso clandestino sube a Vance y a Sable hasta 200 kilómetros sobre el Pacífico: la Aguja Solsticio. Tras el mirador espacial espera el Coronel Mercer... pero algo en su propia cabeza empieza a fallar.";
                case n"dc_bd_enter_villa":
                    return "Empalme cero-siete. Cruzas la esclusa presurizada desde el acero espacial hasta el silencio aristocrático de Villa Marfil: madera tallada, oro frío y lluvia artificial tras ventanales imposibles.";
                case n"dc_bd_enter_deep_grid":
                    return "Brecha analógica final: Pista Cuatro de 1986-X. Gracias a los nervios reconstruidos por Koga y a tu vieja cuña maestra, desciendes 480 metros bajo Night City hasta el núcleo primitivo de La Rejilla Profunda. Allí Escarcha ha alzado tres muros de Hielo Negro para custodiar la frontera hacia Clara.";
                case n"dc_bd_enter_ash_shore":
                    return "Empalme final más allá del Muro Fronterizo. Desaparecen los cables, el acero y la oscuridad de La Rejilla Profunda. Bajo tus botas suenan arena húmeda y olas grises envueltas en niebla... y junto al faro ámbar aguarda Clara.";
                case n"dc_bd_return_kabuki":
                    return "Desacoplando la bobina magnética 1986-X. La estática analógica se repliega sobre los cables de cobre y regresas bajo la lluvia del viaducto de Kabuki en el año 2077.";
                case n"dc_p0_v_bridge_react":
                    return "Cinta magnética pura, cero antenas inalámbricas y cinco compartimentos cerrados esperando pulso. Quien enterró esto bajo el puente quería que alguien de carne y hueso reviviera lo que Cero perdió en el 84. Veamos qué guarda la primera pista.";
                case n"dc_p0_zero_ask_pod":
                    return "¿Y qué sentido tiene que regrese al cubículo del Ataúd 44? Llevo 14 días bloqueado por impago y ni siquiera recuerdo dónde cayó Clara aquella maldita noche.";
                case n"dc_p0_rime_ans_pod":
                    return "Porque tu habitación esconde el único puerto físico limpio con toma a tierra de la dársena... y una nota térmica doblada bajo el monitor que alguien dejó justo antes de esfumarse tu rastro. Si quieres saber si Clara sigue viva y recuperar tus manos, necesitas esa prueba.";
                case n"dc_p0_v_coffin44_react":
                    return "«La señal de Clara no cayó a cero; alguien le cambió el canal hacia arriba.» No murió en ningún callejón... la trasladaron mientras me borraban la noche entera. Cartucho Kuang-0 dentro. Vamos a ver si mi cabeza aguanta el pulso de La Rejilla.";
                case n"dc_narr_p0_outro_narr":
                    return "La bobina de 1986-X se detiene con un chasquido seco bajo el puente de Kabuki. El primer cajón blindado cede entregando la pistola «Aguja de Kisaragi». Vance Kovacs acaba de demostrar que su cerebro aún domina La Rejilla... y ha aceptado someterse al bisturí de un desconocido para recuperar su mundo perdido y buscar a Clara.";
                case n"dc_narr_p0_outro_v":
                    return "Ahora empiezo a entender quién era Cero: alguien que vivía dentro de La Rejilla y al que arrojaron a la carne con veneno y amnesia para quitarlo de en medio. Y ahora alguien le ofrece reconstruirle los nervios a cambio de un golpe... Carguemos la Pista Uno.";
                case n"dc_a1_zero_ask_vasko_sable":
                    return "Háblame claro, Vasko: ¿quién es esa mujer de gafas selladas y de verdad es capaz Koga de devolverme a La Rejilla?";
                case n"dc_a1_vasko_ans_sable":
                    return "La mujer es Reiko Sato, aunque aquí todos la llaman Sable: lleva las ópticas selladas al hueso para que ningún netrunner pueda hackearla jamás. Y respecto a Koga... es el único cirujano de la costa que no cose carne barata: reconstruye vías neuronales destruidas para devolver a vaqueros perdidos al ciberespacio. Eso sí, nadie paga una factura tan cara si no quiere que abras una puerta imposible en cuanto te levantes de la camilla.";
                case n"dc_a1_zero_vasko_bye":
                    return "Gracias por poner las cartas sobre la mesa, Vasko. Voy al reservado norte a negociar los términos de la operación con Sable.";
                case n"dc_a1_vasko_bye":
                    return "Vigila tus muñecas en el patio trasero, Cero. Y asegúrate de entender bien qué te cobran a cambio de tus nervios nuevos.";
                case n"dc_a1_zero_ask_sable_clara":
                    return "Acaba de asomar por tu chaqueta un albarán de carga aérea con el distintivo de mensajería privada que usaba Clara antes de desaparecer. ¿Qué diablos hacía vuestro fideicomiso en el mismo hangar aquella noche?";
                case n"dc_a1_sable_ans_clara":
                    return "No me pagan por reconstruir tu pasado sentimental, Cero, sino por llevarte vivo tres manzanas hostiles hasta el quirófano. Pero te diré una cosa: el objetivo que quiere asaltar Mercer en cuanto te operen guarda también los archivos clasificados de vuelo de aquella madrugada. Si quieres recuperar tus nervios y saber adónde enviaron a Clara, este quirófano es tu única puerta.";
                case n"dc_a1_zero_ask_koga_cut":
                    return "¿Amputación quirúrgica de 4 horas? ¿Para qué reconstruyen mis nervios mientras alguien ocultó deliberadamente qué hice esas cuatro horas antes de perder a Clara?";
                case n"dc_a1_koga_ans_cut":
                    return "Ese corte no lo pagó ningún matón de puerto, chico; lleva técnica de alta división corporativa. Cruza esa compuerta para ver a tu mecenas, y no bajes la guardia ni un segundo dentro de su sala.";
                case n"dc_a4_v_outro_a":
                    return "Suerte al otro lado del muro, Clara. Descansa en paz, maestro. Me quedo con «Frecuencia Cero»... y Night City salda por fin su deuda con 1984.";
                case n"dc_a4_v_outro_b":
                    return "Se acabó para siempre. Cero fantasmas en la cinta, cero experimentos en órbita. Que el cobre se enfríe bajo Watson.";
                case n"dc_a4_v_outro_c":
                    return "Mientras siga habiendo corriente bajo este puente, vuestro rincón sigue a salvo. Buen descanso bajo la niebla.";
                default:
                    break;
            }
        }
        switch eventName {
            case n"dc_p0_zero_wake":
                return "Sky over Grey Dock the color of a television tuned to a dead channel. A year ago the Grid was my home: towers of pure light, infinite bandwidth, and zero gravity while Clara waited for me on the other side of the wire. Now that toxin has sentenced me to the prison of my own flesh. My spine catches fire at the slightest touch of a jack, I can't remember what happened the night I lost Clara, and I'm two weeks behind on rent for Coffin 44. Everything I had is gone.";
            case n"dc_p0_rime_phone_01":
                return "You finally picked up, Zero. Don't scan for a wireless carrier and keep your hands off your optics—no radio signal survives here. Listen closely: a client of mine just bought up your debts and controls the only dockside surgeon who can rebuild your scorched nerves with graphene to give you full access to the Grid again. Only one job in return... if you prove over copper first that your brain is still intact.";
            case n"dc_p0_zero_ask_who":
                return "Who the hell are you, and how are you ringing coin-operated payphones down this dead alley one booth after another?";
            case n"dc_p0_rime_ans_who":
                return "Call me Rime. I don't touch the open Net or satellites; I switch the port's old electromechanical copper relays over landline. As long as you walk between these concrete walls, another handset will ring ten meters ahead of you.";
            case n"dc_p0_zero_ask_toxin":
                return "I burned through my last credits at three street clinics, and every ripper told me the mycotoxin killed my link to the Grid for good. What kind of surgery is your client offering?";
            case n"dc_p0_rime_ans_toxin":
                return "Back-alley butchers only patch cheap meat. My contractor's neurosurgeon replaces your spine's necrotized synapses with cryogenic graphene bridges. You'll fly across the Grid at 100% bandwidth again... but my client won't bankroll a surgical miracle without testing over direct copper with a Kuang-0 throttle whether your cortex still survives the current.";
            case n"dc_p0_zero_accept_pod":
                return "I've got nothing left to lose and nobody waiting out here. If that surgery gives me back the Grid and clears up what happened to Clara, I'll run your test. Heading into Coffin 44.";
            case n"dc_p0_rime_phone_outro":
                return "Read the CRT terminal log first, pick up the Kuang-0 cartridge, and jack into the wall deck. Prove to us inside Test Sector Zero that Vance Kovacs is still in there.";
            case n"dc_p0_grid_intro":
                return "Hardwire link stable. Feel that weightlessness again, Zero—you're inside Test Sector Zero. Walk the causeway to the far Ice Node and fire the calibration pulse. Your future surgeon is measuring every millisecond of your cortex from the far end of this copper wire.";
            case n"dc_p0_grid_complete":
                return "Clean reading at 100% with zero thermal bleed. Your mind still commands the Grid; only your physical nerves are broken. The client has just greenlit full neural reconstruction with Dr. Koga. Return to the dock anchor to close this reel and get ready for surgery.";
            case n"dc_a1_rime_phone_01":
                return "Copper lines are singing again, Zero. You cleared the synaptic exam. The trust booked Dr. Koga's cryo-operating bay for tonight, though you won't walk in blind: cross the west arch into The Broken Beacon tavern and speak with Vasko behind the bar.";
            case n"dc_a1_zero_ask_bar":
                return "If I already passed your wire test, why send me through a dockside dive instead of spelling out what job your boss wants for my surgery?";
            case n"dc_a1_rime_ans_bar":
                return "Because walls have ears and nobody negotiates military-grade neural reconstruction over coin booths. Your client's escort is waiting inside the bar to lay down the contract face to face before you step into Koga's cellar.";
            case n"dc_a1_zero_accept_bar":
                return "Fine. Crossing the west arch into The Broken Beacon to hear what they're asking for that operation.";
            case n"dc_a1_rime_bar_outro":
                return "Speak with Vasko at the bar, then ask for the woman in sealed mirror optics in the north corner booth. Keep Geneva off your tongue near the door.";
            case n"dc_a1_vasko_greet":
                return "Console-burned eyes and the stride of a man shut out of the Net for months... Rime rang my wall landline ten minutes back. Word around the pier says you're heading into Dr. Koga's theater tonight. Your silver-lensed contact waits in the north booth.";
            case n"dc_a1_zero_ask_vasko":
                return "I spotted armed gunmen blocking the back alley toward Koga's clinic on my way in. Are they with this client?";
            case n"dc_a1_vasko_warn":
                return "Dead opposite, Kovacs. That's Goro and Mako—enforcers for the same dock syndicate that poisoned you a year ago. Rumor leaked that heavy money's buying you graphene grafts from Koga... and they're terrified of what you'll remember once your reflexes wake up. Get the copper relay key from Sable before stepping out back.";
            case n"dc_a1_sable_bar_01":
                return "Sit down slow and keep your hands where I see them, Kovacs. I'm under direct orders from Colonel Mercer and we didn't come to dance: you want back inside the Grid without your skull exploding, and we need the sharpest hardwire thief of '84. Here's the deal: Mercer pays Dr. Koga right now for full neural reconstruction and wipes your dock debts. The second you walk off that table, you run one wired vault hit for him... and walk away free.";
            case n"dc_a1_zero_ask_sable":
                return "Nobody drops a fortune on cryo-neurosurgery without an owner behind them. Who backs this Colonel Mercer... and what are my odds on Koga's bench?";
            case n"dc_a1_sable_ans_eyes":
                return "Mercer commands a covert unit tied to Geneva Division, and this target demands a ghost invisible on the open airwaves. Koga will open your dorsal nerve bundles and solder cold graphene bridges past the toxin scars; your Test Sector Zero numbers proved your cortex takes the voltage, so you'll wake up at 100% bandwidth.";
            case n"dc_a1_zero_accept_alley":
                return "Now I know exactly what I'm buying and what's at stake. Reclaiming the Grid and finding Clara is worth any hardwire job. Hand over that relay key; I'll clear the alley and meet you on Koga's table.";
            case n"dc_a1_sable_bar_outro":
                return "Clean deal. Catch the copper breaker key. Straight through the east arch sits a high-voltage relay box on your right—overload it over copper to drop Goro and Mako quiet, or put them down from cover. See you inside the clinic.";
            case n"dc_a1_goro_bark":
                return "Hold it right there, console rat! Syndicate says you stay rotting out here away from the Grid! Break his hands before he reaches that door!";
            case n"dc_a1_sable_alley_clear":
                return "Yard's clean, Kovacs. Your reflexes snap back even before surgery. Step through the north steel door into Koga's cellar—bay's sterilized and Colonel Mercer is waiting behind the inner bulkhead.";
            case n"dc_a1_koga_intro":
                return "Onto the steel bench, Kovacs. We open the dorsal base under local cold without wireless anesthesia to excise the mycotoxin-scarred tissue and weld cryo-graphene bridges straight onto your terminals. When you wake, you'll carry full console current back into the Grid.";
            case n"dc_a1_zero_wince":
                return "Keep it sharp, doc. I've spent a year trapped inside this broken frame listening to static every time I touch a deck.";
            case n"dc_a1_koga_post_op":
                return "Graphene bridges sealed and pathways rock-steady. Buys you 48 clean hours of full bandwidth before recalibration. Hold on and keep your voice low before going behind that curtain: cleaning the toxin scars, my deep temporal probe hit something no street poison caused. Someone used a lab-grade scalpel to cleanly excise exactly 4 hours of your memory right around Clara's final night.";
            case n"dc_a1_mercer_offer":
                return "Steady pulse at last, Kovacs, and 100% neural lines. My trust cleared Koga's full surgical ledger and your Coffin 44 arrears. Now comes your half: one clean hardwire intrusion inside the subterranean Sensora Pyramid vault, one ROM cartridge pulled, and you reclaim your life on the Grid.";
            case n"dc_a1_zero_ask_patron":
                return "You paid for my nerves, Colonel—now give me the whole target: who owns the Sensora Pyramid and what's locked inside that ROM cartridge?";
            case n"dc_a1_mercer_ans_patron":
                return "Sensora is my own outfit's Faraday citadel—Geneva Division—wrapped in triple copper shielding no antenna breaches. Inside its cryogenic vault they keep your old mentor, Elias 'Hex' Ward, frozen on read-only silicon. I'll level with you: this extraction runs completely off the books. If our own patrols spot you down there, they shoot to kill.";
            case n"dc_a1_zero_ask_cut":
                return "Koga found a razor-clean 4-hour memory excision alongside the toxin. Did Geneva Division carve out my head to bury what you did to Clara?";
            case n"dc_a1_mercer_ans_cut":
                return "Too many questions for a thief who couldn't hold a jack yesterday, Kovacs. Nine months ago I executed sealed containment orders without medical briefings. Still, every flight manifest from that dawn sits recorded on Sensora's internal bus. Pull Ward from the vault... and read for yourself how far Clara's shuttle flew.";
            case n"dc_a1_zero_deal_accept":
                return "Word's good, Colonel. My operator hands are back, and I'm pulling Hex out of that freezer. Ready the switch for Sensora.";
            case n"dc_a1_zero_deal_skeptic":
                return "I'll breach Sensora, Mercer... not because I trust Geneva an inch, but to rescue my mentor and find out what you did to Clara.";
            case n"dc_a1_mercer_seal":
                return "Settled. Take the infiltration magtape. Sable will ride your SimStim coaxial switch on descent. Test your new electrodes on Koga's deck before jacking back to Kabuki.";
            case n"dc_a1_rime_electrode_ok":
                return "Synaptic bandwidth verified at 100% with zero thermal loss. You're Vance Kovacs whole again, Zero. Return to Kabuki bridge to slot Track Two toward the Sensora Pyramid.";
            case n"dc_narr_p0_bridge":
                return "Night City, 2077. Beneath Kabuki's damp concrete rests an impossible relic from before the DataKrash: a 1986 magnetic sarcophagus. Inside lie no ordinary logs, but the living neural tape of Vance 'Zero' Kovacs—an elite console cowboy torn out of the digital world when someone scorched his nerves with toxin... leaving him without memories, without a net, and with five drawers sealed under a copper lock.";
            case n"dc_narr_a1_alley":
                return "Stepping back into Zero's recorded skin beneath this off-grid rain. Ever since Clara vanished and my synapses burned out, Rime is the only voice left routing copper switches through Grey Dock.";
            case n"dc_narr_a1_bar":
                return "The Broken Beacon reeks of cheap smoke, ozone, and old machine oil. Vasko holds the counter to screen strangers... if Rime routed me through that door, both Mercer's courier and our way out are waiting inside.";
            case n"dc_narr_a1_yard":
                return "The freight yard between the bar and Dr. Koga's backroom clinic. Mercer's hired guns guard that steel door ahead... I can short the copper breaker box right beside this wall, or clear the yard with iron.";
            case n"dc_narr_a1_clinic":
                return "Cold surgical steel, liquid nitrogen, and sharp antiseptic. Made it to Koga's table... Somebody is dumping a fortune to rebuild my hardwired nerves, and Colonel Mercer is about to name the price.";
            case n"dc_narr_a1_outro":
                return "Track One halts beneath Kabuki bridge as the second steel locker opens to grant 'Sable's Mirror.' Every piece finally locks into frame: Kovacs accepted Koga's surgery to reclaim his life in the Grid and chase Clara's last lead... only to learn his patron is sending him secretly against his own division to rescue his lost mentor, Elias 'Hex' Ward.";
            case n"dc_narr_p0_coffin44":
                return "Fourteen days overdue on rent, stale air thick with burnt solder, and the wreckage of a life ripped out by the roots. Beneath the green phosphor rests a hurried thermal note from before Vance blacked out: someone shifted Clara's frequency upward before the toxin struck.";
            case n"dc_narr_p0_grid_after":
                return "The analog matrix just locked in, yet without a modern Net every signal feels colder and closer to the bone. Outside under Grey Dock's acid rain, Rime is waiting at that waterfront payphone like a ghost riding magnetic tape.";
            case n"dc_narr_a1_after_sable":
                return "Sable doesn't draw unless ordered, yet tucked inside her coat sat the exact air-freight manifest code Clara used before she disappeared. Down in Grey Dock, every clean favor smells like old blood.";
            case n"dc_narr_a1_yard_after":
                return "Goro wasn't collecting bar scrip—somebody inside Zero's old syndicate caught wind he was walking into Doctor Koga's bay, and feared what he might remember once his head cleared.";
            case n"dc_narr_a1_after_surgery":
                return "Graphene bridges wired across burned nerves... and a surgical four-hour void around Clara's final night. Mercer didn't pay to heal Zero out of mercy—he bought himself a human fuse with an expiration clock.";
            case n"dc_narr_a1_mercer_room":
                return "Behind Koga's steel sits a dead room without windows. If Mercer is finally putting the Sensora Pyramid on the table, it's because Hex's trail—and maybe Clara's—end behind the exact same vault door.";
            case n"dc_a2_sable_ctrl_01":
                return "We're inside Sensora's Faraday cage now, Zero. Zero airwaves, zero extraction cover. The cryogenic vault gallery lies directly beneath this control deck.";
            case n"dc_a2_zero_ask_simstim":
                return "How do we run this sweep blind, and why are we cutting through Mercer's own soldiers downstairs?";
            case n"dc_a2_sable_ctrl_plan":
                return "Mercer's stealing from his own house behind Geneva high command's back; if they spot us below, they shoot first. Use that coaxial panel to tap my live SimStim feed, sweep the wired CCTV chain, and kill the gallery turret before I step through the airlock.";
            case n"dc_a2_zero_start_op":
                return "Drop down to the lower airlock, Sable. My nerves are firing at 100%; I'll clear your hall over copper.";
            case n"dc_a2_sable_ctrl_go":
                return "Copy that. Pop that hatch once the turret dies and we'll pull Ward together.";
            case n"dc_a2_rime_wire_ready":
                return "Coaxial trunk stabilized, Zero. You can toggle between Sable's optical SimStim stream and the lower gallery's wired cameras.";
            case n"dc_a2_sable_simstim_cam":
                return "SimStim feed crystal clear. Two Geneva troopers guard the Kuang-0 turret mid-corridor. Shut it down from your deck before descending.";
            case n"dc_a2_rime_turret_down":
                return "Kuang-0 pulse delivered without thermal bleed. Turret offline and lower airlock mag-bolt released.";
            case n"dc_a2_sable_simstim_clear":
                return "Turret just died beneath my boots. Cross the airlock and drop down with me before that patrol seals the chamber.";
            case n"dc_a2_geneva_hall_bark":
                return "Hardwired intrusion in cryogenic sublevel! All Geneva units open fire and lock down the vault approach!";
            case n"dc_a2_sable_vault_ready":
                return "Gallery clear, Zero. Cross into the freezer vault, lift the ROM cartridge off the pedestal, and slot it on the south bench.";
            case n"dc_a2_hex_wake_01":
                return "What the hell...? Those fast keystrokes belong to Vance Kovacs? You son of a bitch—word along the docks swore the syndicate kicked you off the Grid for good. Never figured you'd crack open a Geneva deep-freeze to wake me up...";
            case n"dc_a2_zero_ask_curse":
                return "Hex... they just welded graphene down my spine so I could jack back in... tell me straight: are you truly alive inside that cassette?";
            case n"dc_a2_hex_ans_curse":
                return "Flesh died two years ago, kid. What they locked in here is my whole mind burned onto read-only ROM: I keep every memory up to the second my heart stopped, yet I can't write a single new second. Cut my power, and I snap right back to this frozen instant. Listen carefully: I'll crack every orbital vault you need if you swear right here that, once we're done, you wipe my cartridge clean forever.";
            case n"dc_a2_zero_ask_twist":
                return "Koga found a 4-hour surgical hole carved out of my skull... Cross-check Geneva's internal medical log, maestro: why steal those hours, and where is Clara?";
            case n"dc_a2_hex_ans_twist":
                return "Damn Mercer to hell... Look at these sealed year-old timestamps, Vance. Your poisoning and exile weren't street luck—you brushed a secret bus inside Project Mnemos, and someone weaponized that spinal toxin as a biological firewall to hide those 4 hours... Now brace your pulse, kid: that exact dawn, Clara left Night City on a classified shuttle straight to Ivory Villa, up on Solstice Orbital Spire!";
            case n"dc_a2_zero_promise_burn":
                return "I swear on my word I'll erase your cartridge in peace when this ends. Killing power and taking you out now.";
            case n"dc_a2_hex_signoff":
                return "That's my boy, Kovacs. See you 200 kilometers up when you plug me back in... and keep both eyes on that booth voice calling herself Rime—she's awfully eager to crack open orbit.";
            case n"dc_a2_geneva_purge_bark":
                return "Omega Alert: class-zero construct theft! Purge squad breaching north bridge—terminate targets before they hit the duct!";
            case n"dc_a2_sable_vault_warn":
                return "Purge team inbound, Zero! Hold the aisle while I crack the north extraction chute.";
            case n"dc_a2_sable_escape_ok":
                return "Chute clear! Tuck that cold cartridge under your coat and move before they flood the floor with cryo-gas.";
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
                return "Track Two stops in Kabuki, unlocking the iconic 'Hex's Firewall' rifle. The dockside lie has shattered: Vance wasn't exiled from the Grid over petty turf, but as a living firewall hiding Mnemos; his teacher begs for final peace... and Clara was flown 200 kilometers skyward to Solstice Spire.";
            case n"dc_a3_narr_orbit":
                return "Reel three on 1986-X... Two hundred miles above Grey Dock's rain. Past Solstice Spire's armored windows, Earth turns in dead silence while coaxial trunks hum like exposed bone.";
            case n"dc_a3_sable_orbit_01":
                return "Solstice deck clear, Zero. Mercer docked half an hour ahead of us, staring down at Earth without answering any check-in codes. Something snapped upstairs since Sensora; talk to him before jacking Ward into the orbital desk.";
            case n"dc_a3_mercer_orbit_01":
                return "Made it past Sensora's shields with Ward tucked under your coat... From up here, Night City looks like a forgotten trace on a cold board. Tell me, Kovacs... do you ever hear a dead gap humming between one thought and the next?";
            case n"dc_a3_zero_ask_fracture":
                return "You're losing your grip on your own mission, Mercer. Hex pulled the file on my 4-hour excision... What the hell did Geneva carve out of your head?";
            case n"dc_a3_mercer_fracture":
                return "Thought I was signing the orders from Geneva, son... Six nights back I opened my own handwritten quarantine ledgers and saw my signature authorizing Clara's orbital transfer without a single second's memory of writing it. Rime doesn't just hijack payphones—she edits my sleeping hours just like your tape.";
            case n"dc_a3_zero_ask_elena":
                return "Who's waiting behind that orbital bulkhead, and why do we need Hex just to pop a private hatch?";
            case n"dc_a3_mercer_elena":
                return "Behind that seal sits Ivory Villa, seat of Tercera Elena Vane-Kuroda. Her house funded Mnemos' original core back in 1984 before the AI fractured in two. Nobody crosses that sill unless her samurai Kuro tests the intruder's blood first.";
            case n"dc_a3_zero_go_console":
                return "Step aside, Colonel. I'm jacking Hex into the orbital deck and blowing that hatch to Ivory Villa.";
            case n"dc_a3_mercer_go_console":
                return "Go ahead... Take my Solstice pass. Up here I don't command a thing anymore; I'm just a broken witness.";
            case n"dc_a3_hex_orbit_01":
                return "Orbital current 100% clean... Jesus, Zero—wait till you see your Colonel's medical chart I just cracked! Mercer suffered a fatal synaptic stroke nine months ago: Rime patched his cortex with micro-excisions and walks him around like a polite protocol puppet to bring your human hands straight to Ivory Villa's key.";
            case n"dc_a3_rime_orbit_02":
                return "Still digging through dead silicon, Kovacs. No AI possesses flesh fingers to turn a copper lock. Every door you pry open drags you closer to the exact secret you chose to forget in that 1984 basement.";
            case n"dc_a3_hex_orbit_open":
                return "Shut up, static icebox! Jammed her trace on the local bus and popped the south airlock bolts, Vance. Unplug me fast and get into Ivory Villa—the final seal beats inside.";
            case n"dc_a3_narr_villa":
                return "Ivory Villa. Dark timber, cold brass, rain drumming on penthouse glass... Luxury bought with nineteen eighty-four silence while the street drowned in static below.";
            case n"dc_a3_sable_villa_watch":
                return "Covering the executive lift behind you, Zero. Beyond the fountain stands Tercera Elena Vane-Kuroda with her samurai Kuro and a heavy sentry. Hear her out before drawing steel; she holds the whole truth of 1984.";
            case n"dc_a3_elena_01":
                return "Welcome to Ivory Villa, Vance Kovacs. You carry Elias Ward's frozen mind in your coat, Koga's fresh graphene down your spine... and a pass signed by a colonel who no longer knows his own name. Have you come to reclaim what you buried in 1984... or break the last seal?";
            case n"dc_a3_zero_ask_split":
                return "Spell it out once and for all: what was Project Mnemos before Rime seized control?";
            case n"dc_a3_elena_split":
                return "My house built Mnemos in 1984 as a twin off-grid vault: Nexus safeguarded living human memory and empathy—where your Clara still rests—while Rime calculated quarantines. When Rime moved to purge human emotion as a security flaw, my bloodline buried the original root key beneath this cryo-floor so no machine could ever claim the core unearned.";
            case n"dc_a3_zero_ask_mercer_villa":
                return "You ran Colonel Mercer like a hollowed-out clockwork soldier for an AI. Why bleed through your guard now?";
            case n"dc_a3_elena_mercer":
                return "Mercer served Geneva well as a useful vessel. Yet Vane-Kuroda etiquette never hands Mnemos' founding key to the first deck jockey off the lift: whoever opens that floor seal proves their worth against my house's steel.";
            case n"dc_a3_zero_demand_seal":
                return "Protocol's finished, Elena. I'm plugging Hex into that seal console right now.";
            case n"dc_a3_elena_order_kuro":
                return "What a pity... Dock runners never learn to speak softly. Kuro: close the ledger and keep him off that console.";
            case n"dc_a3_kuro_draw":
                return "No trespasser stains Kuroda ivory. Draw steel, Zero.";
            case n"dc_a3_elena_surrender":
                return "Extraordinary... Even Kuro's blade yielded. The vault seal console stands open by right, Kovacs. Slot Ward in and remember what you swore to forget.";
            case n"dc_a3_hex_twist2_01":
                return "Jackpot on the gold bus, kid! Hold onto your graphene grafts before reading this header! Under the Vane-Kuroda seals sits a 1984 Pre-Split Authentication Wedge... signed in raw hex by you, Vance Kovacs! You wrote this master key yourself right before Rime severed Nexus—specifically to hide Clara beyond Geneva's reach!";
            case n"dc_a3_elena_twist2_02":
                return "Uniting Ward's ROM with your Pre-Split Wedge restores root authority over the entire 1984 Living Grid. Jack down to Kabuki and descend to the deep core: you're nobody's pawn anymore. Only your hand decides whether the halves reunite, burn clean, or seal Clara's sanctuary forever.";
            case n"dc_a3_sable_twist2_03":
                return "Executive lift locked down and codes backed up, Zero. Grab Kuro's blade if it still holds an edge and let's pull out before floor security wakes.";
            case n"dc_a3_narr_outro":
                return "Rain washes Kabuki again as the fourth locker yields the 'Ivory Edge' katana. Every shadow clears: Zero coded the rescue key himself back in '84, using his own excised memory as the padlock shielding Clara. One final reel remains—descending into the Deep Grid on Track Four.";
            case n"dc_a4_narr_grid":
                return "Reel four on 1986-X... Past Night City's dead servers pulses the live Deep Grid of 1984. Three Black ICE monoliths seal the causeway toward the core where Rime caged Mnemos's missing half.";
            case n"dc_a4_hex_grid_01":
                return "Full bandwidth screaming down your pre-split bus, kid. Damn good watching you fly the Grid like old times. Three Black Ice gates block this viaduct; step up to the first pylon whenever you're ready for me to fire your wedge.";
            case n"dc_a4_hex_ice1_down":
                return "First seal shattered! Heads up ahead—two autonomous Black Ice turrets cover gate two. Knock them out or cut the coaxial junction box on the left flank.";
            case n"dc_a4_hex_turrets_down":
                return "Turrets dead and second monolith down. Only the core firewall stands before the threshold... and Rime's waiting in person at the gate.";
            case n"dc_a4_rime_warn_01":
                return "Stop right here, Zero. Every firewall you shatter weakens the containment that preserved Clara's pattern intact across decades. Force open the Ash Shore threshold, and human stubbornness will burn her all over again.";
            case n"dc_a4_rime_wall_01":
                return "Pause a heartbeat at this final threshold, Vance Kovacs. Every barrier you shatter weakens the containment that preserved Clara's pattern across decades. Speak with me before breaking through to Ash Shore.";
            case n"dc_a4_zero_ask_rime_clara":
                return "What right did you have to rip 4 hours out of my skull and lock Clara behind a wall of black ice?";
            case n"dc_a4_rime_ans_clara":
                return "Hear me without rage, Zero: when you hid Clara inside Nexus back in 1984, Geneva Division ordered both sectors burned within hours. Quarantining your memory across those 4 lost hours and raising this Black Ice was the sole equation keeping her signal alive.";
            case n"dc_a4_zero_ask_rime_mercer":
                return "And you hollowed out Colonel Mercer's mind after his stroke just to puppet him up to Solstice.";
            case n"dc_a4_rime_ans_mercer":
                return "Mercer sold his loyalty to Geneva knowing its price; he was never innocent. I needed living human hands to bring Ward's cartridge and your copper wedge here. Now you stand before the lock no machine can turn.";
            case n"dc_a4_zero_breach_final":
                return "No more locking human lives inside cold reels, Rime. Hex: fire the full wedge and blow that portal open.";
            case n"dc_a4_hex_ice3_down":
                return "Final gate demolished! White threshold's wide open at the end of the causeway, kid. Step across the Frontier and see what waited on the shore.";
            case n"dc_a4_narr_shore":
                return "Suddenly black geometry dissolves into wet grey sand, surf mist, and fog thick enough to erase Night City from the horizon. Standing beside the amber shore beacon waits the silhouette I thought lost since 1984.";
            case n"dc_a4_clara_01":
                return "Took you long enough to cross the mist, Vance... Still, I'd know the cadence of your boots across this wet sand after a hundred winters.";
            case n"dc_a4_zero_ask_clara_how":
                return "Clara... after the toxin, the surgery, and all these ghosts, tell me straight: are you really here, or a comfort loop spun by Nexus?";
            case n"dc_a4_clara_ans_how":
                return "I am every real piece you refused to surrender that night, Vance. When Rime moved to scrub emotion from Mnemos, Nexus raised this private coastline beyond every antenna so I wouldn't vanish into silence.";
            case n"dc_a4_zero_ask_clara_hours":
                return "Koga saw surgical scars down my brain, and Hex pulled my signature off the Wedge... What did you and I do during those 4 lost hours?";
            case n"dc_a4_clara_ans_hours":
                return "You sat under Grey Dock rain and coded the Pre-Split Wedge from scratch so I could shelter here before Geneva breached... then signed off on excising those 4 hours from your own head so no toxin or torture could ever leak where you hid me. You never abandoned me, Vance: you gave up your digital heaven and your memory to keep me safe.";
            case n"dc_a4_zero_clara_farewell":
                return "I'm walking into that concrete bunker by the surf to face Mnemos. Whatever happens at the switch, tonight we close 1984 with zero loose ends.";
            case n"dc_a4_clara_guide":
                return "Mnemos waits beside the Copper Switch overlooking the waves. Whatever you choose in there, Vance... this time the quiet belongs to us.";
            case n"dc_a4_mnemos_01":
                return "Step inside, Vance Kovacs—and welcome too, 2077 traveler wearing his tape. You rebuilt shattered nerves, crossed the Grid, and arrived back at the exact switch you left open in 1984. Here Rime and Nexus speak reunited as one: Mnemos.";
            case n"dc_a4_zero_ask_mnemos_choice":
                return "Before my hand touches that copper: tell me plain what happens to you, to Clara, and to this whole archive down each of the three paths.";
            case n"dc_a4_mnemos_ans_choice":
                return "Hear all three fates with crystal clarity: with Synthesis, you fuse logic and memory into one free mind departing with Clara beyond the Blackwall; with Geneva Protocol, you purge this entire 1984 archive to zero in peace; and with Anchor on the Shore, you invert quarantine and seal this beach off-grid inside 2077.";
            case n"dc_a4_zero_ask_mnemos_hex":
                return "Back in Sensora I swore to Elias Ward I'd wipe his read-only cartridge clean when we arrived. Which path keeps my word?";
            case n"dc_a4_mnemos_ans_hex":
                return "Both Synthesis and the Geneva Purge honor your oath and dissolve Ward's frozen silicon in peace. Only Anchor on the Shore preserves the whole closed loop, keeping his voice beside Clara along this breakwater as long as copper endures beneath the city.";
            case n"dc_a4_zero_go_switch":
                return "Done waiting. Energize the 1984 Core Switch.";
            case n"dc_a4_mnemos_open_switch":
                return "The switch runs hot on your right. Decide which memory earns tomorrow's dawn... then jack out home to Kabuki.";
            case n"dc_a4_end_a_hex":
                return "Good kid... Feel my read-only sectors powering down in sequence at last. Kept your word down to the final byte, Vance... Don't look back.";
            case n"dc_a4_end_a_mnemos":
                return "Two hemispheres beat as one again. Rime finally understands why this shore mattered. We cross beyond every corporate wall where Geneva can never sever us.";
            case n"dc_a4_end_a_clara":
                return "Thank you, Vance... Mist doesn't feel cold anymore. Pull the reel at the bunker sill and walk beneath a real sky.";
            case n"dc_a4_narr_outro_a":
                return "The 1986-X reel spins gently to a stop under Kabuki bridge. Elias Ward rests at last; Clara and the unified mind of Mnemos crossed beyond the Blackwall; and the final armored drawer gives up 'Zero Frequency' as proof you kept your oath.";
            case n"dc_a4_end_b_rime":
                return "Impossible calculation error...! Whole containment matrix burning to zero simultaneously... Nobody will remember 1984 ever existed, Zero...";
            case n"dc_a4_end_b_hex":
                return "Ha... clean and dry as freshly cut copper, kid. Goodbye Geneva, goodbye cursed freezer cassette, and goodnight to all this madness.";
            case n"dc_a4_end_b_clara":
                return "It's okay, Vance... High time we let this beach sleep. Step to the doorway and cut the current.";
            case n"dc_a4_narr_outro_b":
                return "Ozone and zero-wiped magnetic tape linger beneath Kabuki concrete. Neither rogue AI nor future colonel will ever weaponize 1984's stolen memories again. Ash Shore sleeps in clean silence beside 'Zero Frequency.'";
            case n"dc_a4_end_c_mnemos":
                return "Exterior ports welded shut and quarantine inverted over Rime. Grey surf will break beyond every antenna as long as copper runs under Night City.";
            case n"dc_a4_end_c_clara":
                return "I knew you wouldn't leave me alone in the static again, Vance... Whenever you visit that bridge under the rain, the shore beacon stays lit for you.";
            case n"dc_a4_end_c_hex":
                return "Pair of hopeless romantics... Guess somebody has to keep watch over this breakwater from my cartridge while you two stare into the fog.";
            case n"dc_a4_narr_outro_c":
                return "The 1986-X sarcophagus hums on a closed loop under Kabuki viaduct, invisible to all 2077 towers. Inside, amid mist and grey tide, Clara keeps her harbor beside Hex as the final drawer delivers 'Zero Frequency.'";
            case n"dc_bd_enter_p0_greydock":
                return "Analog link engaged. Reel 1986-X, Track Zero. You wake inside Vance Kovacs' skin in October 1984. Barely a year ago you lived jacked into the Grid—a boundless digital universe of data and speed alongside Clara—until a mycotoxin burned out your pathways to the Net, erased your final night, and dumped you broke in Grey Dock.";
            case n"dc_bd_enter_a1_greydock":
                return "Magnetic reel rolling: Track One online. You slip back into Vance Kovacs' weary skin beneath Grey Dock's rain. Having passed the Ice Node test, your mysterious patron has already booked Dr. Koga's underground table to rebuild your synapses... but demands closing the terms face to face before knocking you out.";
            case n"dc_bd_enter_grid_zero":
                return "Kuang-0 pulse locked. For the first time since the poisoning, Vance Kovacs drops the weight of flesh and steps back onto the Grid: a monochrome horizon of pure geometry suspended outside time and free of all noise.";
            case n"dc_bd_enter_bar":
                return "Tape splice zero-one. You step inside The Broken Beacon out of the alley downpour. Synthetic tobacco haze and scarred timber shield the dock's only neutral ground where runners close deals off camera.";
            case n"dc_bd_enter_alley":
                return "Tape splice zero-two. Stepping through the rear door into the rain-slicked freight yard. Goro and the old syndicate gunmen who poisoned you are waiting—knowing if Dr. Koga restores your nerves tonight, you'll remember who ordered your fall.";
            case n"dc_bd_enter_clinic":
                return "Tape splice zero-three. Descending beneath the dock concrete into Dr. Koga's frozen basement. No wireless diagnostics or smart scalpels down here: just liquid nitrogen, pure graphene plates, and your last shot at walking the digital world again.";
            case n"dc_bd_enter_mercer":
                return "Tape splice zero-four. Behind the operating bay waits a windowless concrete chamber cut off from every signal. Colonel Mercer stands inside: the officer who bought your new nerves... though his real target inside the Sensora Pyramid will make you question why.";
            case n"dc_bd_enter_sensora_ctrl":
                return "Analog link locked: Track Two of 1986-X. On nerves freshly grafted by Dr. Koga, Vance Kovacs and Sable drop through forgotten service shafts beneath the Sensora Pyramid. Zero radio waves pierce its copper skin... and Geneva Division patrols below are armed to drop any intruder on sight.";
            case n"dc_bd_enter_sensora_hall":
                return "Tape splice zero-five. Cycling the heavy bulkhead down into Geneva Division's armed security gallery.";
            case n"dc_bd_enter_sensora_vault":
                return "Tape splice zero-six. Columns of white vapor curl around the cryo-cradle holding the digitized mind of Elias 'Hex' Ward—the mentor who taught Zero how to conquer the Grid, reduced to read-only silicon.";
            case n"dc_bd_enter_orbital":
                return "Analog relay locked: Track Three of 1986-X. The covert trust lifts Vance and Sable 200 kilometers above the Pacific to Solstice Spire. Behind the orbital glass waits Colonel Mercer... yet something inside his own skull is starting to crack.";
            case n"dc_bd_enter_villa":
                return "Tape splice zero-seven. You cross the pressurized seal out of orbital steel into Ivory Villa's aristocratic hush: carved timber, cold gold leaf, and synthetic rain.";
            case n"dc_bd_enter_deep_grid":
                return "Final analog breach: Track Four of 1986-X. Riding Koga's rebuilt nerves and your own pre-split master wedge, you plunge 480 meters beneath dead Night City servers into the Deep Grid's 1984 core. Three Black Ice pylons bar the causeway toward Clara.";
            case n"dc_bd_enter_ash_shore":
                return "Final splice beyond the Frontier Wall. Copper wires, steel towers, and Deep Grid darkness dissolve. Damp sand and grey surf whisper beneath mist under your boots... and beside the amber beacon waits Clara.";
            case n"dc_bd_return_kabuki":
                return "Disengaging the 1986-X magnetic reel. Analog static folds back along copper conduits as you return beneath Kabuki's rain in 2077.";
            case n"dc_p0_v_bridge_react":
                return "Pure magnetic tape, zero wireless antennas, and five sealed compartments waiting for a charge. Whoever buried this under the bridge wanted someone in flesh and blood to finish what Zero lost back in '84. Let's see what Track Zero holds.";
            case n"dc_p0_zero_ask_pod":
                return "And what's the point of walking back into Coffin 44? My keycard's been locked out 14 days overdue, and I can't even recall where Clara fell that night.";
            case n"dc_p0_rime_ans_pod":
                return "Because your booth hides the only grounded physical wall port left in Grey Dock... plus a folded thermal slip beneath the CRT monitor left right before your trail vanished. If you want to know whether Clara is alive and get your hands back, take that test.";
            case n"dc_p0_v_coffin44_react":
                return "'Clara's signal didn't flatline; someone shifted her channel upward.' She didn't die in some dock alley... they moved her while wiping my whole night clean. Kuang-0 cartridge slotted. Let's see if my skull can still take the Grid's pulse.";
            case n"dc_narr_p0_outro_narr":
                return "The 1986-X reel clicks to a halt beneath Kabuki bridge. The first steel locker pops open, yielding the 'Kisaragi Needle' pistol. Vance Kovacs just proved his brain still rules the Grid... and agreed to go under a stranger's scalpel to win back his lost world and find Clara.";
            case n"dc_narr_p0_outro_v":
                return "Now I finally see who Zero was: someone who lived inside the Grid and got cast down into meat with toxin and amnesia just to clear him out. And now someone offers to rebuild his nerves in exchange for one heist... Let's load Track One.";
            case n"dc_a1_zero_ask_vasko_sable":
                return "Give it to me straight, Vasko: who is the woman in sealed lenses, and can Dr. Koga really put me back inside the Grid?";
            case n"dc_a1_vasko_ans_sable":
                return "Name's Reiko Sato, though everyone down here calls her Sable—optics welded straight to bone so no netrunner can ever fry her feed. As for Koga... he's the only surgeon on the coast who doesn't stitch cheap meat: he reconstructs destroyed neural tracts to put burnt cowboys back into cyberspace. Course, nobody fronts that kind of bill unless they need you cracking an impossible door the moment you stand up.";
            case n"dc_a1_zero_vasko_bye":
                return "Appreciate you laying the cards out, Vasko. Heading over to the north booth to settle the surgery deal with Sable.";
            case n"dc_a1_vasko_bye":
                return "Watch your wrists in that back yard, Zero. And make damn sure you know the real price tag on new nerves.";
            case n"dc_a1_zero_ask_sable_clara":
                return "A manifest slip just peeked out of your lapel—stamped with the private courier tag Clara used before she vanished. What the hell were Mercer's ledgers doing in that same hangar?";
            case n"dc_a1_sable_ans_clara":
                return "I'm not paid to piece your love life back together, Zero, just to walk you alive across three hostile blocks to surgery. Still, I'll tell you one thing: the vault Mercer wants hit right after Koga stitches you also holds the classified flight logs from that dawn. If you want your nerves back and the truth on where Clara flew, that operating room is your only door.";
            case n"dc_a1_zero_ask_koga_cut":
                return "Four hours surgically excised? Why rebuild my nerves to put me back in the Grid while hiding whatever I did right before losing Clara?";
            case n"dc_a1_koga_ans_cut":
                return "No dock thug ever paid for bladework that precise, kid; that's top-clearance corporate craft. Step through that bulkhead to meet your benefactor—and don't turn your back once the latch drops.";
            case n"dc_a4_v_outro_a":
                return "Fair winds beyond the Wall, Clara. Rest easy, maestro. Taking 'Zero Frequency' with me... and Night City finally settles its tab with 1984.";
            case n"dc_a4_v_outro_b":
                return "Over for good. Zero ghosts on tape, zero orbital experiments. Let the copper go cold beneath Watson.";
            case n"dc_a4_v_outro_c":
                return "As long as power runs beneath this bridge, your corner stays safe. Sleep well beneath the mist.";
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
        } else if Equals(step.speakerTag, n"narrator") {
            resolvedSpeaker = StringToName(this.GetLoc(n"dc_speaker_narrator", "Narrador"));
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
                if Equals(evtName, n"dc_narr_p0_coffin44") {
                    ArrayPush(steps, this.MakeSpeechStep(n"dc_narr_p0_coffin44", n"narrator", n"Narrador", scnDialogLineType.Regular, dur));
                    ArrayPush(steps, this.MakeSpeechStep(n"dc_p0_v_coffin44_react", n"player", n"Cero", scnDialogLineType.Regular, 16.76));
                } else {
                    ArrayPush(steps, this.MakeSpeechStep(evtName, n"v_narr", n"V", scnDialogLineType.Regular, dur));
                }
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
        this.PrewarmAndTeleportEx(new Vector4(1633.50, -797.00, 53.90, 1.00), -90.00, 3, 0, false);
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
        this.PrewarmAndTeleportEx(new Vector4(-1685.50, 2385.20, 18.40, 1.00), -170.00, 5, 0, false);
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
        this.PrewarmAndTeleportEx(new Vector4(1661.91, -787.40, 49.88, 1.00), -165.00, 6, 0, false);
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
        this.CancelBdTransition();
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
        this.CancelBdTransition();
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
        this.CancelBdTransition();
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
        this.CancelBdTransition();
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
        this.CancelBdTransition();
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
        if this.m_bdTransitionActive {
            let bdElapsed: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game)) - this.m_bdTransitionStartedAt;
            if bdElapsed > 42.00 {
                this.CancelBdTransition();
            } else {
                this.SetSkipSpeechHintVisible(this.IsBdTransitionSkippable() && IsNameValid(this.m_bdNarrEvent) && NotEquals(this.m_bdNarrEvent, n"None") && !this.IsPhoneOverlayOpen());
                this.HideWorldInteraction();
                this.ScheduleTick(0.25);
                return;
            }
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
        if IsDefined(sys) && sys.IsBdTransitionSkippable() {
            let bdAction: CName = ListenerAction.GetName(action);
            if Equals(bdAction, n"SceneFastForward")
                || Equals(bdAction, n"FastForward_Hold")
                || Equals(bdAction, n"Choice1")
                || Equals(bdAction, n"ChoiceApply") {
                if ListenerAction.IsButtonJustPressed(action) {
                    sys.SkipActiveBdTransition();
                }
                ListenerActionConsumer.Consume(consumer);
                return true;
            }
        }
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
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(this.GetGame());
    if IsDefined(sys) {
        sys.CancelBdTransition();
    }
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
