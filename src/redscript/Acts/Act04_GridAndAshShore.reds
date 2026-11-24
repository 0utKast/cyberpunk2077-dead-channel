// ============================================================================
// Dead Channel (Canal Muerto) — Acto IV Completo (Final):
// «La Rejilla Profunda y La Orilla de Ceniza» + 3 Finales RPG
// Base Game 2.x (0 ep1):
//   - Subzona 4A (loc == 12): Fortaleza de Hielo Negro en La Rejilla Profunda (-480 m),
//     3 barreras físicas de Hielo Negro con Hex, 2 torretas autónomas (combate o corte coaxial),
//     confrontación con Escarcha y Portal de la Frontera.
//   - Subzona 4B (loc == 13): La Orilla de Ceniza bajo niebla densa (costa NW Base Game 2.x),
//     encuentro con Clara, búnker brutalista de hormigón frente al mar con Mnemos
//     y Conmutador de Núcleo de 1984 (Final A: Síntesis / Final B: Protocolo Ginebra / Final C: Ancla en la Orilla).
// ============================================================================

module DeadChannel

public class DeadChannelAct04Handler extends IScriptable {
    private let m_sys: wref<DeadChannelSystem>;

    // Terminal de Kabuki
    private let m_kabukiTermId: EntityID;
    private let m_kabukiTermPos: Vector4;

    // Subzona 4A: La Rejilla Profunda (loc == 12, Z = -480.00 m)
    private let m_iceWall1Id: EntityID;
    private let m_iceWall2Id: EntityID;
    private let m_iceWall3Id: EntityID;
    private let m_gate1TermId: EntityID;
    private let m_cutoffBoxId: EntityID;
    private let m_turretLId: EntityID;
    private let m_turretRId: EntityID;
    private let m_gate2TermId: EntityID;
    private let m_gate3TermId: EntityID;
    private let m_portalId: EntityID;
    private let m_turretLConfigured: Bool;
    private let m_turretLArmed: Bool;
    private let m_turretRConfigured: Bool;
    private let m_turretRArmed: Bool;
    private let m_deepGridDiagLogged: Bool;

    // Subzona 4B: La Orilla de Ceniza (loc == 13, costa NW real Base Game 2.x)
    private let m_shoreBeaconId: EntityID;
    private let m_bunkerId: EntityID;
    private let m_coreSwitchId: EntityID;
    private let m_extractId: EntityID;
    private let m_claraId: EntityID;
    private let m_claraWsId: EntityID;
    private let m_mnemosId: EntityID;
    private let m_mnemosWsId: EntityID;

    private let m_bunkerFloorReady: Bool;
    private let m_bunkerFloorZ: Float;
    private let m_shoreStreamWaitTicks: Int32;
    private let m_shoreDiagLogged: Bool;
    private let m_shoreSpawnFloorFixed: Bool;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.m_kabukiTermId = new EntityID();
        this.m_kabukiTermPos = new Vector4(-1148.55, 1659.40, 22.80, 1.00);
        this.ResetRuntimeFlags();
    }

    private final func ResetRuntimeFlags() -> Void {
        this.m_iceWall1Id = new EntityID();
        this.m_iceWall2Id = new EntityID();
        this.m_iceWall3Id = new EntityID();
        this.m_gate1TermId = new EntityID();
        this.m_cutoffBoxId = new EntityID();
        this.m_turretLId = new EntityID();
        this.m_turretRId = new EntityID();
        this.m_gate2TermId = new EntityID();
        this.m_gate3TermId = new EntityID();
        this.m_portalId = new EntityID();
        this.m_turretLConfigured = false;
        this.m_turretLArmed = false;
        this.m_turretRConfigured = false;
        this.m_turretRArmed = false;
        this.m_deepGridDiagLogged = false;

        this.m_shoreBeaconId = new EntityID();
        this.m_bunkerId = new EntityID();
        this.m_coreSwitchId = new EntityID();
        this.m_extractId = new EntityID();
        this.m_claraId = new EntityID();
        this.m_claraWsId = new EntityID();
        this.m_mnemosId = new EntityID();
        this.m_mnemosWsId = new EntityID();

        this.m_bunkerFloorReady = false;
        this.m_bunkerFloorZ = 1.65;
        this.m_shoreStreamWaitTicks = 0;
        this.m_shoreDiagLogged = false;
        this.m_shoreSpawnFloorFixed = false;
    }

    public final func GetKabukiBridgeBasePos() -> Vector4 = new Vector4(-1148.55, 1659.40, 22.80, 1.00);

    // Subzona 4A: La Rejilla Profunda (loc == 12, suelo sólido exacto Z = -480.00 m)
    public final func GetDeepGridSpawnPos() -> Vector4 = new Vector4(-1120.00, 2028.00, -479.65, 1.00);
    public final func GetDeepGridSpawnYaw() -> Float = 0.00;
    public final func GetGate1TermPos() -> Vector4 = new Vector4(-1120.00, 2039.20, -480.00, 1.00);
    public final func GetIceWall1Pos() -> Vector4 = new Vector4(-1120.00, 2042.00, -480.00, 1.00);
    public final func GetCutoffBoxPos() -> Vector4 = new Vector4(-1125.60, 2050.50, -480.00, 1.00);
    public final func GetTurretLPos() -> Vector4 = new Vector4(-1124.20, 2055.50, -480.00, 1.00);
    public final func GetTurretRPos() -> Vector4 = new Vector4(-1115.80, 2055.50, -480.00, 1.00);
    public final func GetGate2TermPos() -> Vector4 = new Vector4(-1120.00, 2059.20, -480.00, 1.00);
    public final func GetIceWall2Pos() -> Vector4 = new Vector4(-1120.00, 2062.00, -480.00, 1.00);
    public final func GetGate3TermPos() -> Vector4 = new Vector4(-1120.00, 2077.20, -480.00, 1.00);
    public final func GetIceWall3Pos() -> Vector4 = new Vector4(-1120.00, 2080.00, -480.00, 1.00);
    public final func GetPortalPos() -> Vector4 = new Vector4(-1120.00, 2090.50, -480.00, 1.00);

    // Subzona 4B: La Orilla de Ceniza (loc == 13, costa NW aislada Base Game 2.x)
    public final func GetShoreSpawnPos() -> Vector4 = new Vector4(-2406.50, 3533.00, 1.45, 1.00);
    public final func GetShoreSpawnYaw() -> Float = 82.00;
    public final func GetShoreBeaconPos() -> Vector4 = new Vector4(-2413.20, 3537.50, 1.25, 1.00);
    public final func GetClaraBasePos() -> Vector4 = new Vector4(-2414.50, 3536.20, 1.25, 1.00);
    public final func GetClaraYaw() -> Float = -105.00;
    public final func GetBunkerCenterXY() -> Vector4 = new Vector4(-2426.00, 3534.50, 1.45, 1.00);
    public final func GetMnemosOffset() -> Vector4 = new Vector4(-1.20, 1.40, 0.02, 0.00);
    public final func GetMnemosYaw() -> Float = -115.00;
    public final func GetCoreSwitchOffset() -> Vector4 = new Vector4(-1.60, -1.50, 0.00, 0.00);
    public final func GetCoreSwitchYaw() -> Float = 35.00;
    public final func GetExtractBasePos() -> Vector4 = new Vector4(-2420.20, 3537.60, 1.45, 1.00);

    private final func SafeShorePos(pos: Vector4) -> Vector4 {
        let z: Float = this.m_sys.FindFloorZInRange(pos, 1.50, 8.00, 4.00);
        return new Vector4(pos.X, pos.Y, MaxF(0.45, z), 1.00);
    }

    private final func GetBunkerWorldPos() -> Vector4 {
        let baseXY: Vector4 = this.GetBunkerCenterXY();
        return new Vector4(baseXY.X, baseXY.Y, this.m_bunkerFloorZ, 1.00);
    }

    private final func GetMnemosWorldPos() -> Vector4 {
        let b: Vector4 = this.GetBunkerWorldPos();
        let off: Vector4 = this.GetMnemosOffset();
        return new Vector4(b.X + off.X, b.Y + off.Y, b.Z + off.Z, 1.00);
    }

    private final func GetCoreSwitchWorldPos() -> Vector4 {
        let b: Vector4 = this.GetBunkerWorldPos();
        let off: Vector4 = this.GetCoreSwitchOffset();
        return new Vector4(b.X + off.X, b.Y + off.Y, b.Z + off.Z, 1.00);
    }

    private final func GetLiveNpcPosOrFallback(npcId: EntityID, fallback: Vector4, maxZDelta: Float) -> Vector4 {
        if EntityID.IsDefined(npcId) {
            let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
            if IsDefined(des) && des.IsSpawned(npcId) {
                let obj: ref<GameObject> = des.GetEntity(npcId) as GameObject;
                if IsDefined(obj) {
                    let livePos: Vector4 = obj.GetWorldPosition();
                    if AbsF(livePos.Z - fallback.Z) <= maxZDelta && this.m_sys.ComputeDistanceSq(livePos, fallback) <= 900.00 {
                        return livePos;
                    }
                }
            }
        }
        return fallback;
    }

    private final func AllPinPaths() -> array<String> {
        return [
            "quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid/mp_a4_kabuki"
        ];
    }

    public final func CleanupEntities() -> Void {
        if IsDefined(this.m_sys) {
            this.m_sys.StopNpcWorkspotById(this.m_claraId);
            this.m_sys.StopNpcWorkspotById(this.m_mnemosId);
            this.m_sys.HideSimStimHud();
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelKabukiBridge");
            ses.DespawnTagged(n"DeadChannelDeepGridIceWall1");
            ses.DespawnTagged(n"DeadChannelDeepGridIceWall2");
            ses.DespawnTagged(n"DeadChannelDeepGridIceWall3");
            ses.DespawnTagged(n"DeadChannelDeepGridGate1");
            ses.DespawnTagged(n"DeadChannelDeepGridCutoff");
            ses.DespawnTagged(n"DeadChannelDeepGridTurretL");
            ses.DespawnTagged(n"DeadChannelDeepGridTurretR");
            ses.DespawnTagged(n"DeadChannelDeepGridGate2");
            ses.DespawnTagged(n"DeadChannelDeepGridGate3");
            ses.DespawnTagged(n"DeadChannelDeepGridPortal");
            ses.DespawnTagged(n"DeadChannelShoreBeacon");
            ses.DespawnTagged(n"DeadChannelAshBunker");
            ses.DespawnTagged(n"DeadChannelCoreSwitchConsole");
            ses.DespawnTagged(n"DeadChannelAct4Extract");
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            des.DeleteTagged(n"DeadChannelClara");
            des.DeleteTagged(n"DeadChannelMnemos");
            des.DeleteTagged(n"DC_WS_A4_ClaraShore");
            des.DeleteTagged(n"DC_WS_A4_MnemosBunker");
        }
        if IsDefined(this.m_sys) {
            this.m_sys.EnsureNpcImmortal(this.m_claraId, false, n"DeadChannelStorySafe");
            this.m_sys.EnsureNpcImmortal(this.m_mnemosId, false, n"DeadChannelStorySafe");
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.ResetWorkspotTracking();
        }
        this.ResetRuntimeFlags();
    }

    public final func ResetJournalAndFacts() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);

        this.m_sys.DeactivateJournalPinList(this.AllPinPaths());
        if IsDefined(jm) {
            let descPaths: array<String> = [
                "quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid/desc_a4_01",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/02_a4_breach_ice_1/desc_a4_02",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/03_a4_neutralize_turrets/desc_a4_03",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/04_a4_confront_rime_portal/desc_a4_04",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/05_a4_meet_clara/desc_a4_05",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/06_a4_confront_mnemos/desc_a4_06",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/07_a4_core_switch_choice/desc_a4_07",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/08_a4_final_extract/desc_a4_08",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/desc_a4_done"
            ];
            for dp in descPaths {
                jm.ChangeEntryState(dp, "gameJournalQuestDescription", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            let objPaths: array<String> = [
                "quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/02_a4_breach_ice_1",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/03_a4_neutralize_turrets",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/04_a4_confront_rime_portal",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/05_a4_meet_clara",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/06_a4_confront_mnemos",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/07_a4_core_switch_choice",
                "quests/side_quest/dead_channel_act4_quest/phase_act4/08_a4_final_extract"
            ];
            for op in objPaths {
                jm.ChangeEntryState(op, "gameJournalQuestObjective", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            jm.ChangeEntryState("quests/side_quest/dead_channel_act4_quest/phase_act4", "gameJournalQuestPhase", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("quests/side_quest/dead_channel_act4_quest", "gameJournalQuest", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
        }

        if IsDefined(qs) {
            qs.SetFact(n"dc_act04_stage", 0);
            qs.SetFact(n"dc_act04_done", 0);
            qs.SetFact(n"dc_act04_ending", 0);
            qs.SetFact(n"dc_a4_ice1_down", 0);
            qs.SetFact(n"dc_a4_turrets_down", 0);
            qs.SetFact(n"dc_a4_ice2_down", 0);
            qs.SetFact(n"dc_a4_ice3_down", 0);
            qs.SetFact(n"dc_a4_rime_greeted", 0);
            qs.SetFact(n"dc_a4_asked_rime_clara", 0);
            qs.SetFact(n"dc_a4_asked_rime_mercer", 0);
            qs.SetFact(n"dc_a4_clara_greeted", 0);
            qs.SetFact(n"dc_a4_asked_clara_how", 0);
            qs.SetFact(n"dc_a4_asked_clara_hours", 0);
            qs.SetFact(n"dc_a4_mnemos_greeted", 0);
            qs.SetFact(n"dc_a4_asked_mnemos_paths", 0);
            qs.SetFact(n"dc_a4_asked_mnemos_hex", 0);
            qs.SetFact(n"dc_a4_switch_unlocked", 0);
            qs.SetFact(n"dc_a4_narr_grid", 0);
            qs.SetFact(n"dc_a4_narr_shore", 0);
            qs.SetFact(n"dc_a4_narr_outro", 0);
        }
    }

    private final func ResolveStageObjAndDesc(stage: Int32, out objPath: String, out descPath: String) -> Void {
        switch stage {
            case 1:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid/desc_a4_01";
                break;
            case 2:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/02_a4_breach_ice_1";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/02_a4_breach_ice_1/desc_a4_02";
                break;
            case 3:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/03_a4_neutralize_turrets";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/03_a4_neutralize_turrets/desc_a4_03";
                break;
            case 4:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/04_a4_confront_rime_portal";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/04_a4_confront_rime_portal/desc_a4_04";
                break;
            case 5:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/05_a4_meet_clara";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/05_a4_meet_clara/desc_a4_05";
                break;
            case 6:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/06_a4_confront_mnemos";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/06_a4_confront_mnemos/desc_a4_06";
                break;
            case 7:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/07_a4_core_switch_choice";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/07_a4_core_switch_choice/desc_a4_07";
                break;
            case 8:
                objPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/08_a4_final_extract";
                descPath = "quests/side_quest/dead_channel_act4_quest/phase_act4/08_a4_final_extract/desc_a4_08";
                break;
            default:
                objPath = "";
                descPath = "";
                break;
        }
    }

    private final func ResolveStagePinPath(stage: Int32) -> String {
        if stage == 1 {
            return "quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid/mp_a4_kabuki";
        }
        return "";
    }

    public final func ActivateObjectiveStage(stage: Int32, notify: Bool) -> Void {
        if !IsDefined(this.m_sys) || stage < 1 || stage > 8 {
            return;
        }
        let questPath: String = "quests/side_quest/dead_channel_act4_quest";
        let phasePath: String = "quests/side_quest/dead_channel_act4_quest/phase_act4";
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage);
        this.m_sys.ActivateObjectiveWithPin(400 + stage, questPath, phasePath, objPath, pinPath, descPath, this.AllPinPaths(), notify);
    }

    private final func AdvanceStage(qs: ref<QuestsSystem>, jm: ref<JournalManager>, prevObj: String, nextStage: Int32) -> Void {
        if IsDefined(qs) && qs.GetFact(n"dc_act04_stage") < nextStage {
            qs.SetFact(n"dc_act04_stage", nextStage);
            if IsDefined(jm) && NotEquals(prevObj, "") {
                jm.ChangeEntryState(prevObj, "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(nextStage, true);
        }
    }

    // --- Gestión de Torretas Hielo Negro en Subzona 4A ---

    public final func IsAct04Turret(id: EntityID) -> Bool {
        return EntityID.IsDefined(id) && (Equals(id, this.m_turretLId) || Equals(id, this.m_turretRId));
    }

    private final func DisableAct04TurretById(id: EntityID) -> Void {
        if !EntityID.IsDefined(id) || !IsDefined(this.m_sys) {
            return;
        }
        let turret: ref<SecurityTurret> = GameInstance.FindEntityByID(this.m_sys.GetGameInstance(), id) as SecurityTurret;
        if IsDefined(turret) {
            let ps: ref<SecurityTurretControllerPS> = turret.GetDevicePS() as SecurityTurretControllerPS;
            if IsDefined(ps) {
                ps.DcDisableSecurityTurret();
            }
        }
    }

    private final func IsSingleTurretDown(game: GameInstance, id: EntityID, ses: ref<StaticEntitySystem>) -> Bool {
        if !EntityID.IsDefined(id) || !IsDefined(ses) || !ses.IsSpawned(id) {
            return false;
        }
        let turret: ref<SecurityTurret> = GameInstance.FindEntityByID(game, id) as SecurityTurret;
        if !IsDefined(turret) {
            return true;
        }
        let ps: ref<SecurityTurretControllerPS> = turret.GetDevicePS() as SecurityTurretControllerPS;
        if !IsDefined(ps) {
            return turret.IsDead();
        }
        return turret.IsDead() || !ps.IsON() || ps.IsDisabled() || ps.IsBroken();
    }

    public final func OnTurretSubverted(turretId: EntityID) -> Void {
        this.DisableAct04TurretById(turretId);
        let game: GameInstance = this.m_sys.GetGameInstance();
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if IsDefined(qs) && qs.GetFact(n"dc_a4_turrets_down") == 0
            && this.IsSingleTurretDown(game, this.m_turretLId, ses)
            && this.IsSingleTurretDown(game, this.m_turretRId, ses) {
            this.MarkTurretsNeutralized(qs);
        }
    }

    private final func MarkTurretsNeutralized(qs: ref<QuestsSystem>) -> Void {
        if !IsDefined(qs) || qs.GetFact(n"dc_a4_turrets_down") > 0 {
            return;
        }
        qs.SetFact(n"dc_a4_turrets_down", 1);
        this.DisableAct04TurretById(this.m_turretLId);
        this.DisableAct04TurretById(this.m_turretRId);
        this.m_sys.PlaySfx(n"dc_sfx_relay_surge");
        this.m_sys.ShowRelicBanner(n"dc_banner_a4_turrets", "[REJILLA PROFUNDA] Torretas desconectadas — Rompe la Barrera 2");
        if !this.m_sys.m_isPlayingDialogueSequence {
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_hex_turrets_down", n"hex", n"Hex", scnDialogLineType.Holocall, 7.36));
            this.m_sys.StartSpeechSequence(steps, 0);
        }
    }

    // --- Cuadros de Diálogo Nativos del Acto IV ---

    public final func ShowRimeWallDialogHub() -> Void {
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let askedClara: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_asked_rime_clara") > 0;
        let askedMercer: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_asked_rime_mercer") > 0;

        let choices: array<ListChoiceData>;
        let optionIds: array<Int32>;

        if !askedClara {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_rime_clara", "¿Por qué me quitaste cuatro horas y encerraste a Clara?"), false, false));
            ArrayPush(optionIds, 11);
        }
        if !askedMercer {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_rime_mercer", "También vaciaste la mente de Mercer en Solsticio."), false, false));
            ArrayPush(optionIds, 12);
        }

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_rime_breach", "[ROMPER BARRERA 3] Se acabó, Escarcha. Hex, rompe el sello final."), true, false));
        ArrayPush(optionIds, 13);

        this.m_sys.PushDialogHub(n"dc_act04_rime_wall", this.m_sys.GetLoc(n"dc_hub_a4_gate3_title", "Cortafuegos Final de Escarcha"), choices, optionIds);
    }

    public final func ShowClaraShoreDialogHub() -> Void {
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let askedHow: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_asked_clara_how") > 0;
        let askedHours: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_asked_clara_hours") > 0;

        let choices: array<ListChoiceData>;
        let optionIds: array<Int32>;

        if !askedHow {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_clara_how", "Clara... ¿eres de verdad tú o una simulación de Nexo?"), false, false));
            ArrayPush(optionIds, 21);
        }
        if !askedHours {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_clara_hours", "¿Qué pasó exactamente durante esas cuatro horas borradas?"), false, false));
            ArrayPush(optionIds, 22);
        }

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_clara_go", "Espérame junto al mar. Resolveré esto en el búnker."), true, false));
        ArrayPush(optionIds, 23);

        this.m_sys.PushDialogHub(n"dc_act04_clara", this.m_sys.GetLoc(n"dc_hub_a4_clara_title", "Clara — Eco en la Orilla"), choices, optionIds);
    }

    public final func ShowMnemosBunkerDialogHub() -> Void {
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let askedPaths: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_asked_mnemos_paths") > 0;
        let askedHex: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_asked_mnemos_hex") > 0;

        let choices: array<ListChoiceData>;
        let optionIds: array<Int32>;

        if !askedPaths {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_mnemos_paths", "¿Qué significa exactamente cada una de las tres rutas?"), false, false));
            ArrayPush(optionIds, 31);
        }
        if !askedHex {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_mnemos_hex", "Le juré a Hex que borraría su cartucho al llegar aquí."), false, false));
            ArrayPush(optionIds, 32);
        }

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_mnemos_switch", "[IR AL CONMUTADOR] Abre ya el Conmutador de Núcleo 1984."), true, false));
        ArrayPush(optionIds, 33);

        this.m_sys.PushDialogHub(n"dc_act04_mnemos", this.m_sys.GetLoc(n"dc_hub_a4_mnemos_title", "Mnemos — Núcleo Soberano 1984"), choices, optionIds);
    }

    public final func ShowCoreSwitchDialogHub() -> Void {
        let choices: array<ListChoiceData>;
        let optionIds: array<Int32>;

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_end_synth", "[FINAL A — LA SÍNTESIS] Fusionar a Escarcha y Nexo más allá del Muro (Cumplir con Hex)"), true, false));
        ArrayPush(optionIds, 41);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_end_geneva", "[FINAL B — PROTOCOLO GINEBRA] Purgar a Escarcha y todo el archivo de 1984"), true, false));
        ArrayPush(optionIds, 42);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_end_shore", "[FINAL C — ANCLA EN LA ORILLA] Sellar la Orilla fuera de red (Salvar a Clara y Hex)"), true, false));
        ArrayPush(optionIds, 43);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_switch_crt", "Consultar Archivo CRT 1984 (Expedientes #19–#21)"), false, false));
        ArrayPush(optionIds, 44);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a4_switch_leave", "Apartarse del conmutador"), false, false));
        ArrayPush(optionIds, 45);

        this.m_sys.PushDialogHub(n"dc_act04_core_switch", this.m_sys.GetLoc(n"dc_hub_a4_switch_title", "Conmutador de Núcleo de 1984"), choices, optionIds);
    }

    public final func ReopenDialogHub(ownerTag: CName) -> Void {
        if Equals(ownerTag, n"dc_act04_rime_wall") {
            this.ShowRimeWallDialogHub();
        } else if Equals(ownerTag, n"dc_act04_clara") {
            this.ShowClaraShoreDialogHub();
        } else if Equals(ownerTag, n"dc_act04_mnemos") {
            this.ShowMnemosBunkerDialogHub();
        } else if Equals(ownerTag, n"dc_act04_core_switch") {
            this.ShowCoreSwitchDialogHub();
        }
    }

    public final func HandleDialogOption(ownerTag: CName, optionId: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let steps: array<ref<DeadChannelSpeechStep>>;

        if Equals(ownerTag, n"dc_act04_rime_wall") {
            if optionId == 11 {
                qs.SetFact(n"dc_a4_asked_rime_clara", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_ask_rime_clara", n"player", n"Cero", scnDialogLineType.Regular, 4.88));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_rime_ans_clara", n"rime", n"Escarcha", scnDialogLineType.Holocall, 11.46));
                this.m_sys.StartSpeechSequence(steps, 511);
                return true;
            }
            if optionId == 12 {
                qs.SetFact(n"dc_a4_asked_rime_mercer", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_ask_rime_mercer", n"player", n"Cero", scnDialogLineType.Regular, 4.96));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_rime_ans_mercer", n"rime", n"Escarcha", scnDialogLineType.Holocall, 10.97));
                this.m_sys.StartSpeechSequence(steps, 512);
                return true;
            }
            if optionId == 13 {
                qs.SetFact(n"dc_a4_ice3_down", 1);
                this.DespawnIceWallByIndex(3);
                this.m_sys.PlaySfx(n"dc_sfx_ice_shatter");
                this.m_sys.ShowRelicBanner(n"dc_banner_a4_portal", "[REJILLA PROFUNDA] Portal abierto — Cruza hacia La Orilla de Ceniza");
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_breach_final", n"player", n"Cero", scnDialogLineType.Regular, 7.48));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_hex_ice3_down", n"hex", n"Hex", scnDialogLineType.Holocall, 11.40));
                this.m_sys.StartSpeechSequence(steps, 513);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act04_clara") {
            if optionId == 21 {
                qs.SetFact(n"dc_a4_asked_clara_how", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_ask_clara_how", n"player", n"Cero", scnDialogLineType.Regular, 7.06));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_clara_ans_how", n"clara", n"Clara", scnDialogLineType.Regular, 14.53));
                this.m_sys.StartSpeechSequence(steps, 521);
                return true;
            }
            if optionId == 22 {
                qs.SetFact(n"dc_a4_asked_clara_hours", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_ask_clara_hours", n"player", n"Cero", scnDialogLineType.Regular, 6.40));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_clara_ans_hours", n"clara", n"Clara", scnDialogLineType.Regular, 13.38));
                this.m_sys.StartSpeechSequence(steps, 522);
                return true;
            }
            if optionId == 23 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_clara_farewell", n"player", n"Cero", scnDialogLineType.Regular, 9.06));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_clara_guide", n"clara", n"Clara", scnDialogLineType.Regular, 12.45));
                this.m_sys.StartSpeechSequence(steps, 523);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act04_mnemos") {
            if optionId == 31 {
                qs.SetFact(n"dc_a4_asked_mnemos_paths", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_ask_mnemos_choice", n"player", n"Cero", scnDialogLineType.Regular, 6.04));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_mnemos_ans_choice", n"mnemos", n"Mnemos", scnDialogLineType.Regular, 16.61));
                this.m_sys.StartSpeechSequence(steps, 531);
                return true;
            }
            if optionId == 32 {
                qs.SetFact(n"dc_a4_asked_mnemos_hex", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_ask_mnemos_hex", n"player", n"Cero", scnDialogLineType.Regular, 7.25));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_mnemos_ans_hex", n"mnemos", n"Mnemos", scnDialogLineType.Regular, 11.96));
                this.m_sys.StartSpeechSequence(steps, 532);
                return true;
            }
            if optionId == 33 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_zero_go_switch", n"player", n"Cero", scnDialogLineType.Regular, 6.04));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_mnemos_open_switch", n"mnemos", n"Mnemos", scnDialogLineType.Regular, 10.92));
                this.m_sys.StartSpeechSequence(steps, 533);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act04_core_switch") {
            if optionId == 41 {
                qs.SetFact(n"dc_act04_ending", 1);
                this.m_sys.PlaySfx(n"dc_sfx_core_switch");
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_a_hex", n"hex", n"Hex", scnDialogLineType.Holocall, 11.12));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_a_mnemos", n"mnemos", n"Mnemos", scnDialogLineType.Regular, 12.76));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_a_clara", n"clara", n"Clara", scnDialogLineType.Regular, 10.40));
                this.m_sys.StartSpeechSequence(steps, 541);
                return true;
            }
            if optionId == 42 {
                qs.SetFact(n"dc_act04_ending", 2);
                this.m_sys.PlaySfx(n"dc_sfx_core_switch");
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_b_rime", n"rime", n"Escarcha", scnDialogLineType.Holocall, 10.17));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_b_hex", n"hex", n"Hex", scnDialogLineType.Holocall, 11.00));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_b_clara", n"clara", n"Clara", scnDialogLineType.Regular, 8.98));
                this.m_sys.StartSpeechSequence(steps, 542);
                return true;
            }
            if optionId == 43 {
                qs.SetFact(n"dc_act04_ending", 3);
                this.m_sys.PlaySfx(n"dc_sfx_core_switch");
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_c_mnemos", n"mnemos", n"Mnemos", scnDialogLineType.Regular, 9.60));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_c_clara", n"clara", n"Clara", scnDialogLineType.Regular, 8.68));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a4_end_c_hex", n"hex", n"Hex", scnDialogLineType.Holocall, 9.80));
                this.m_sys.StartSpeechSequence(steps, 543);
                return true;
            }
            if optionId == 44 {
                this.m_sys.OpenCrtArchiveTerminal(21, n"None", n"None", 0.00);
                return true;
            }
            if optionId == 45 {
                this.m_sys.m_interactionGuardUntil = EngineTime.ToFloat(GameInstance.GetSimTime(game)) + 0.45;
                return true;
            }
            return false;
        }
        return false;
    }

    public final func OnPostSpeech(actionId: Int32) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);

        if actionId == 510 || actionId == 511 || actionId == 512 {
            if qs.GetFact(n"dc_act04_stage") == 4 && qs.GetFact(n"dc_a4_ice3_down") == 0 {
                this.ShowRimeWallDialogHub();
            }
            return;
        }
        if actionId == 513 {
            qs.SetFact(n"dc_a4_rime_greeted", 0);
            this.SyncSimStimHudFromState(12, 4, qs);
            return;
        }
        if actionId == 520 || actionId == 521 || actionId == 522 {
            if qs.GetFact(n"dc_act04_stage") == 5 {
                this.ShowClaraShoreDialogHub();
            }
            return;
        }
        if actionId == 523 {
            qs.SetFact(n"dc_a4_clara_greeted", 0);
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act4_quest/phase_act4/05_a4_meet_clara", 6);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            return;
        }
        if actionId == 530 || actionId == 531 || actionId == 532 {
            if qs.GetFact(n"dc_act04_stage") == 6 {
                this.ShowMnemosBunkerDialogHub();
            }
            return;
        }
        if actionId == 533 {
            qs.SetFact(n"dc_a4_mnemos_greeted", 0);
            qs.SetFact(n"dc_a4_switch_unlocked", 1);
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act4_quest/phase_act4/06_a4_confront_mnemos", 7);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            return;
        }
        if actionId == 541 || actionId == 542 || actionId == 543 {
            qs.SetFact(n"dc_a4_switch_unlocked", 1);
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act4_quest/phase_act4/07_a4_core_switch_choice", 8);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            return;
        }
    }

    public final func OnPostTeleport(postActionId: Int32) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if postActionId == 501 {
            this.m_deepGridDiagLogged = false;
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a4_ready", "[CANAL MUERTO — ACTO IV] La Rejilla Profunda (1984)");
            if IsDefined(qs) && qs.GetFact(n"dc_a4_narr_grid") == 0 {
                qs.SetFact(n"dc_a4_narr_grid", 1);
                let stepsG: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsG, this.m_sys.MakeSpeechStep(n"dc_a4_narr_grid", n"v_narr", n"V", scnDialogLineType.Regular, 18.21));
                ArrayPush(stepsG, this.m_sys.MakeSpeechStep(n"dc_a4_hex_grid_01", n"hex", n"Hex", scnDialogLineType.Holocall, 14.68));
                this.m_sys.StartSpeechSequence(stepsG, 0);
            }
        } else if postActionId == 502 {
            this.m_shoreDiagLogged = false;
            this.m_shoreSpawnFloorFixed = false;
            this.m_shoreStreamWaitTicks = 0;
            this.m_sys.HideSimStimHud();
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act4_quest/phase_act4/04_a4_confront_rime_portal", 5);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            if IsDefined(qs) && qs.GetFact(n"dc_a4_narr_shore") == 0 {
                qs.SetFact(n"dc_a4_narr_shore", 1);
                let stepsS: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsS, this.m_sys.MakeSpeechStep(n"dc_a4_narr_shore", n"v_narr", n"V", scnDialogLineType.Regular, 16.04));
                this.m_sys.StartSpeechSequence(stepsS, 0);
            }
            if IsDefined(player) {
                this.EnsureShorePropsAndActors(player, qs.GetFact(n"dc_act04_stage"), qs);
            }
        } else if postActionId == 504 {
            this.PlayOutroOnce(qs, n"dc_a4_narr_outro_a", 17.25);
        } else if postActionId == 505 {
            this.PlayOutroOnce(qs, n"dc_a4_narr_outro_b", 15.16);
        } else if postActionId == 506 {
            this.PlayOutroOnce(qs, n"dc_a4_narr_outro_c", 17.14);
        }
    }

    private final func PlayOutroOnce(qs: ref<QuestsSystem>, evtName: CName, dur: Float) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(qs) || qs.GetFact(n"dc_a4_narr_outro") > 0 {
            return;
        }
        qs.SetFact(n"dc_a4_narr_outro", 1);
        let steps: array<ref<DeadChannelSpeechStep>>;
        ArrayPush(steps, this.m_sys.MakeSpeechStep(evtName, n"v_narr", n"V", scnDialogLineType.Regular, dur));
        this.m_sys.StartSpeechSequence(steps, 0);
    }

    // --- Despliegue de Entidades Acto IV ---

    private final func DespawnIceWallByIndex(idx: Int32) -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) {
            return;
        }
        if idx == 1 {
            ses.DespawnTagged(n"DeadChannelDeepGridIceWall1");
            this.m_iceWall1Id = new EntityID();
        } else if idx == 2 {
            ses.DespawnTagged(n"DeadChannelDeepGridIceWall2");
            this.m_iceWall2Id = new EntityID();
        } else if idx == 3 {
            ses.DespawnTagged(n"DeadChannelDeepGridIceWall3");
            this.m_iceWall3Id = new EntityID();
        }
    }

    private final func EnsureKabukiBridgeSpawned(player: ref<PlayerPuppet>) -> Void {
        let basePos: Vector4 = this.GetKabukiBridgeBasePos();
        if this.m_sys.ComputeDistanceSq(player.GetWorldPosition(), basePos) > 4900.00 {
            return;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() && !this.m_sys.IsStaticPropAliveOrSpawning(this.m_kabukiTermId) {
            ses.DespawnTagged(n"DeadChannelKabukiBridge");
            let zG: Float = this.m_sys.FindGroundZ(basePos);
            this.m_kabukiTermPos = new Vector4(basePos.X, basePos.Y, zG, 1.00);
            this.m_kabukiTermId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_kabuki_sarcophagus.ent",
                this.m_kabukiTermPos,
                -95.00,
                n"DeadChannelKabukiBridge"
            );
        }
    }

    public final func EnsureDeepGridProps(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        this.m_sys.EnsureDeepGridShellSpawned();
        let game: GameInstance = this.m_sys.GetGameInstance();
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return;
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_gate1TermId) {
            ses.DespawnTagged(n"DeadChannelDeepGridGate1");
            this.m_gate1TermId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_grid_ice_node.ent", this.GetGate1TermPos(), 180.00, n"DeadChannelDeepGridGate1");
        }
        if qs.GetFact(n"dc_a4_ice1_down") == 0 {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_iceWall1Id) {
                ses.DespawnTagged(n"DeadChannelDeepGridIceWall1");
                this.m_iceWall1Id = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_black_ice_wall.ent", this.GetIceWall1Pos(), 0.00, n"DeadChannelDeepGridIceWall1");
            }
        } else if EntityID.IsDefined(this.m_iceWall1Id) {
            this.DespawnIceWallByIndex(1);
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_cutoffBoxId) {
            ses.DespawnTagged(n"DeadChannelDeepGridCutoff");
            this.m_cutoffBoxId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_alley_hardwire_box.ent", this.GetCutoffBoxPos(), -90.00, n"DeadChannelDeepGridCutoff");
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_turretLId) {
            ses.DespawnTagged(n"DeadChannelDeepGridTurretL");
            this.m_turretLConfigured = false;
            this.m_turretLArmed = false;
            this.m_turretLId = this.m_sys.SpawnStaticPropEx(
                r"base\\gameplay\\devices\\security_systems\\security_turret\\security_turret_1_nav.ent",
                n"security_turret_1_default",
                this.GetTurretLPos(),
                0.00,
                180.00,
                n"DeadChannelDeepGridTurretL"
            );
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_turretRId) {
            ses.DespawnTagged(n"DeadChannelDeepGridTurretR");
            this.m_turretRConfigured = false;
            this.m_turretRArmed = false;
            this.m_turretRId = this.m_sys.SpawnStaticPropEx(
                r"base\\gameplay\\devices\\security_systems\\security_turret\\security_turret_1_nav.ent",
                n"security_turret_1_default",
                this.GetTurretRPos(),
                0.00,
                180.00,
                n"DeadChannelDeepGridTurretR"
            );
        }

        let armNow: Bool = stage == 3 && qs.GetFact(n"dc_a4_ice1_down") > 0 && qs.GetFact(n"dc_a4_turrets_down") == 0;
        if EntityID.IsDefined(this.m_turretLId) && ses.IsSpawned(this.m_turretLId) {
            let tL: ref<SecurityTurret> = GameInstance.FindEntityByID(game, this.m_turretLId) as SecurityTurret;
            if IsDefined(tL) && IsDefined(tL.GetDevicePS()) {
                let psL: ref<SecurityTurretControllerPS> = tL.GetDevicePS() as SecurityTurretControllerPS;
                if IsDefined(psL) {
                    if qs.GetFact(n"dc_a4_turrets_down") > 0 {
                        if psL.IsON() {
                            psL.DcDisableSecurityTurret();
                        }
                    } else if armNow && !this.m_turretLArmed && !tL.IsDead() && psL.IsON() {
                        psL.DcConfigureSecurityTurret(true);
                        this.m_turretLArmed = true;
                    } else if !this.m_turretLConfigured {
                        psL.DcConfigureSecurityTurret(false);
                        this.m_turretLConfigured = true;
                    }
                }
            }
        }
        if EntityID.IsDefined(this.m_turretRId) && ses.IsSpawned(this.m_turretRId) {
            let tR: ref<SecurityTurret> = GameInstance.FindEntityByID(game, this.m_turretRId) as SecurityTurret;
            if IsDefined(tR) && IsDefined(tR.GetDevicePS()) {
                let psR: ref<SecurityTurretControllerPS> = tR.GetDevicePS() as SecurityTurretControllerPS;
                if IsDefined(psR) {
                    if qs.GetFact(n"dc_a4_turrets_down") > 0 {
                        if psR.IsON() {
                            psR.DcDisableSecurityTurret();
                        }
                    } else if armNow && !this.m_turretRArmed && !tR.IsDead() && psR.IsON() {
                        psR.DcConfigureSecurityTurret(true);
                        this.m_turretRArmed = true;
                    } else if !this.m_turretRConfigured {
                        psR.DcConfigureSecurityTurret(false);
                        this.m_turretRConfigured = true;
                    }
                }
            }
        }
        if stage == 3 && qs.GetFact(n"dc_a4_turrets_down") == 0
            && this.IsSingleTurretDown(game, this.m_turretLId, ses)
            && this.IsSingleTurretDown(game, this.m_turretRId, ses) {
            this.MarkTurretsNeutralized(qs);
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_gate2TermId) {
            ses.DespawnTagged(n"DeadChannelDeepGridGate2");
            this.m_gate2TermId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_grid_ice_node.ent", this.GetGate2TermPos(), 180.00, n"DeadChannelDeepGridGate2");
        }
        if qs.GetFact(n"dc_a4_ice2_down") == 0 {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_iceWall2Id) {
                ses.DespawnTagged(n"DeadChannelDeepGridIceWall2");
                this.m_iceWall2Id = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_black_ice_wall.ent", this.GetIceWall2Pos(), 0.00, n"DeadChannelDeepGridIceWall2");
            }
        } else if EntityID.IsDefined(this.m_iceWall2Id) {
            this.DespawnIceWallByIndex(2);
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_gate3TermId) {
            ses.DespawnTagged(n"DeadChannelDeepGridGate3");
            this.m_gate3TermId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_grid_ice_node.ent", this.GetGate3TermPos(), 180.00, n"DeadChannelDeepGridGate3");
        }
        if qs.GetFact(n"dc_a4_ice3_down") == 0 {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_iceWall3Id) {
                ses.DespawnTagged(n"DeadChannelDeepGridIceWall3");
                this.m_iceWall3Id = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_black_ice_wall.ent", this.GetIceWall3Pos(), 0.00, n"DeadChannelDeepGridIceWall3");
            }
        } else if EntityID.IsDefined(this.m_iceWall3Id) {
            this.DespawnIceWallByIndex(3);
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_portalId) {
            ses.DespawnTagged(n"DeadChannelDeepGridPortal");
            this.m_portalId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_grid_core_portal.ent", this.GetPortalPos(), 180.00, n"DeadChannelDeepGridPortal");
        }

        if !this.m_deepGridDiagLogged && IsDefined(player) {
            this.m_deepGridDiagLogged = true;
            let pp: Vector4 = player.GetWorldPosition();
            FTLog("[DeadChannel][Act4] DeepGrid loc12 stage=" + ToString(stage) + " pZ=" + FloatToStringPrec(pp.Z, 2));
        }
    }

    public final func EnsureShorePropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() || !IsDefined(des) || !des.IsReady() {
            return;
        }

        let bunkerProbe: Vector4 = this.GetBunkerCenterXY();
        let claraProbe: Vector4 = this.GetClaraBasePos();
        let hasBunkerTerrain: Bool = this.m_sys.HasStaticFloorNear(bunkerProbe, 1.50, 8.00, 4.00);
        let hasClaraTerrain: Bool = this.m_sys.HasStaticFloorNear(claraProbe, 1.50, 8.00, 4.00);
        if (!hasBunkerTerrain || !hasClaraTerrain) && this.m_shoreStreamWaitTicks < 14 {
            this.m_shoreStreamWaitTicks += 1;
            return;
        }

        if !this.m_bunkerFloorReady {
            let rawBunkerZ: Float = this.m_sys.FindFloorZInRange(bunkerProbe, 1.50, 8.00, 4.00);
            this.m_bunkerFloorZ = MaxF(1.25, rawBunkerZ + 0.45);
            this.m_bunkerFloorReady = true;
        }

        let bunkerPos: Vector4 = this.GetBunkerWorldPos();
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_bunkerId) {
            ses.DespawnTagged(n"DeadChannelAshBunker");
            this.m_bunkerId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_ash_bunker.ent", bunkerPos, 0.00, n"DeadChannelAshBunker");
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_coreSwitchId) {
            ses.DespawnTagged(n"DeadChannelCoreSwitchConsole");
            this.m_coreSwitchId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_core_switch_console.ent",
                this.GetCoreSwitchWorldPos(),
                this.GetCoreSwitchYaw(),
                n"DeadChannelCoreSwitchConsole"
            );
        }

        let beaconPos: Vector4 = this.SafeShorePos(this.GetShoreBeaconPos());
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_shoreBeaconId) {
            ses.DespawnTagged(n"DeadChannelShoreBeacon");
            this.m_shoreBeaconId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_shore_beacon.ent", beaconPos, -45.00, n"DeadChannelShoreBeacon");
        }

        let exPos: Vector4 = this.SafeShorePos(this.GetExtractBasePos());
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_extractId) {
            ses.DespawnTagged(n"DeadChannelAct4Extract");
            this.m_extractId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_return_anchor_terminal.ent", exPos, -25.00, n"DeadChannelAct4Extract");
        }

        // Clara en la orilla
        let claraPos: Vector4 = this.SafeShorePos(claraProbe);
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_claraWsId) {
            this.m_claraWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_clara_shore.ent", claraPos, this.GetClaraYaw(), n"DC_WS_A4_ClaraShore");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_claraId) {
            this.m_claraId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Clara", claraPos, this.GetClaraYaw(), n"DeadChannelClara", n"default");
        }
        this.m_sys.EnsureNpcImmortal(this.m_claraId, true, n"DeadChannelStorySafe");
        if EntityID.IsDefined(this.m_claraId) && des.IsSpawned(this.m_claraId) {
            this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_claraId) as NPCPuppet, player);
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_claraId, this.m_claraWsId, n"clara_shore");
        this.m_sys.RefreshAmbientNpcPresence(this.m_claraId, n"clara", player);

        // Mnemos dentro del búnker de hormigón (usando m_bunkerFloorZ exacto)
        let mnemosPos: Vector4 = this.GetMnemosWorldPos();
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_mnemosWsId) {
            this.m_mnemosWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_mnemos_bunker.ent", mnemosPos, this.GetMnemosYaw(), n"DC_WS_A4_MnemosBunker");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_mnemosId) {
            this.m_mnemosId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Mnemos", mnemosPos, this.GetMnemosYaw(), n"DeadChannelMnemos", n"default");
        }
        this.m_sys.EnsureNpcImmortal(this.m_mnemosId, true, n"DeadChannelStorySafe");
        if EntityID.IsDefined(this.m_mnemosId) && des.IsSpawned(this.m_mnemosId) {
            this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_mnemosId) as NPCPuppet, player);
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_mnemosId, this.m_mnemosWsId, n"mnemos_bunker");
        this.m_sys.RefreshAmbientNpcPresence(this.m_mnemosId, n"mnemos", player);

        if !this.m_shoreSpawnFloorFixed && IsDefined(player) && this.m_sys.HasStaticFloorNear(this.GetShoreSpawnPos(), 1.50, 8.00, 4.00) {
            this.m_shoreSpawnFloorFixed = true;
            let pPos: Vector4 = player.GetWorldPosition();
            let sGround: Float = this.m_sys.FindFloorZInRange(pPos, pPos.Z, 8.00, 4.00);
            if pPos.Z < (sGround - 0.50) || pPos.Z < 0.00 {
                let angFix: EulerAngles;
                angFix.Yaw = this.GetShoreSpawnYaw();
                GameInstance.GetTeleportationFacility(this.m_sys.GetGameInstance()).Teleport(
                    player,
                    new Vector4(pPos.X, pPos.Y, MaxF(0.65, sGround) + 0.16, 1.00),
                    angFix
                );
            }
        }

        if !this.m_shoreDiagLogged && IsDefined(player) {
            this.m_shoreDiagLogged = true;
            let ppS: Vector4 = player.GetWorldPosition();
            FTLog("[DeadChannel][Act4] Shore loc13 stage=" + ToString(stage)
                + " pZ=" + FloatToStringPrec(ppS.Z, 2)
                + " claraZ=" + FloatToStringPrec(claraPos.Z, 2)
                + " bunkerZ=" + FloatToStringPrec(bunkerPos.Z, 2)
                + " exZ=" + FloatToStringPrec(exPos.Z, 2));
        }
    }

    // --- Finalización en Kabuki y Recompensa Definitiva ---

    private final func CompleteAct4InKabuki(player: ref<PlayerPuppet>) -> Void {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);

        this.m_sys.HideSimStimHud();
        let endingChoice: Int32 = IsDefined(qs) ? qs.GetFact(n"dc_act04_ending") : 1;
        if endingChoice < 1 || endingChoice > 3 {
            endingChoice = 1;
        }

        let relicId: TweakDBID = t"Items.DeadChannel_Relic_Synthesis";
        if endingChoice == 2 {
            relicId = t"Items.DeadChannel_Relic_Geneva";
        } else if endingChoice == 3 {
            relicId = t"Items.DeadChannel_Relic_AshShore";
        }
        if IsDefined(ts) && IsDefined(player) {
            if ts.GetItemQuantity(player, ItemID.FromTDBID(relicId)) == 0 {
                this.m_sys.GiveItemDelayed(relicId, 1, 0.90);
            }
        }

        if qs.GetFact(n"dc_act04_done") == 0 {
            qs.SetFact(n"dc_act04_done", 1);
            qs.SetFact(n"dc_act04_stage", 9);

            if qs.GetFact(n"dc_act04_rewarded") == 0 {
                qs.SetFact(n"dc_act04_rewarded", 1);
                if IsDefined(ts) && IsDefined(player) {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.money"), 4500);
                    this.m_sys.GiveItemDelayed(t"Items.Preset_Quasar_DeadChannel", 1, 1.30);
                }
                let xpEvt: ref<ExperiencePointsEvent> = new ExperiencePointsEvent();
                xpEvt.amount = 1800;
                xpEvt.type = gamedataProficiencyType.Level;
                xpEvt.isDebug = false;
                player.QueueEvent(xpEvt);
            }

            if IsDefined(jm) {
                this.m_sys.DeactivateJournalPinList(this.AllPinPaths());
                jm.ChangeEntryState("quests/side_quest/dead_channel_act4_quest/phase_act4/08_a4_final_extract", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act4_quest/phase_act4/desc_a4_done", "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act4_quest", "gameJournalQuest", gameJournalEntryState.Succeeded, JournalNotifyOption.Notify);
            }
            this.m_sys.ClearMappin();
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a4_done", "[CANAL MUERTO COMPLETADO] Recompensa final (+4.500 €$ y «Frecuencia Cero»)");
        }

        let outroPostAction: Int32 = 504;
        if endingChoice == 2 {
            outroPostAction = 505;
        } else if endingChoice == 3 {
            outroPostAction = 506;
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, outroPostAction);
        this.m_sys.RequestDelayedCheckpoint(1.80);
    }

    public final func ExecuteKabukiJackIn(player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        if !IsDefined(qs) {
            return false;
        }
        this.m_sys.ClearAmbientLookAts();
        this.m_sys.ResetWorkspotTracking();
        this.m_sys.PlaySfx(n"dc_sfx_tape_boot");
        if qs.GetFact(n"dc_act04_done") > 0 {
            qs.SetFact(n"dc_act04_rewarded", 1);
            this.CleanupEntities();
            this.ResetJournalAndFacts();
            qs.SetFact(n"dc_act04_stage", 1);
            this.ActivateObjectiveStage(1, false);
        }
        if qs.GetFact(n"dc_act04_stage") < 2 {
            qs.SetFact(n"dc_act04_stage", 2);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_act4_quest/phase_act4/01_a4_kabuki_deep_grid", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(2, true);
        }
        this.m_sys.PrewarmAndTeleport(this.GetDeepGridSpawnPos(), this.GetDeepGridSpawnYaw(), 12, 501);
        return true;
    }

    // --- Interacciones [F] Acto IV (kind 400..409) ---

    public final func HandleInteraction(kind: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !IsDefined(qs) {
            return false;
        }

        // 400 = Terminal 1986-X en Kabuki
        if kind == 400 {
            this.m_sys.ShowKabukiTerminalHub(true, true);
            return true;
        }

        // 401 = Pilón Barrera 1 (Hielo Negro 1)
        if kind == 401 {
            if qs.GetFact(n"dc_a4_ice1_down") == 0 {
                qs.SetFact(n"dc_a4_ice1_down", 1);
                this.DespawnIceWallByIndex(1);
                this.m_sys.PlaySfx(n"dc_sfx_ice_shatter");
                this.m_sys.ShowRelicBanner(n"dc_banner_a4_ice1", "[REJILLA PROFUNDA] Barrera 1 destruida — ¡Neutraliza las torretas!");
                this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act4_quest/phase_act4/02_a4_breach_ice_1", 3);
                let steps1: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps1, this.m_sys.MakeSpeechStep(n"dc_a4_hex_ice1_down", n"hex", n"Hex", scnDialogLineType.Holocall, 15.14));
                this.m_sys.StartSpeechSequence(steps1, 0);
            }
            return true;
        }

        // 402 = Caja Coaxial Izquierda (Apagar Torretas de Hielo Negro)
        if kind == 402 {
            this.MarkTurretsNeutralized(qs);
            return true;
        }

        // 403 = Pilón Barrera 2
        if kind == 403 {
            if qs.GetFact(n"dc_a4_turrets_down") == 0 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_ice2_locked", "[HIELO ACTIVO] Derriba las dos torretas o corta la caja coaxial del lado izquierdo");
                return true;
            }
            if qs.GetFact(n"dc_a4_ice2_down") == 0 {
                qs.SetFact(n"dc_a4_ice2_down", 1);
                this.DespawnIceWallByIndex(2);
                this.m_sys.PlaySfx(n"dc_sfx_ice_shatter");
                this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act4_quest/phase_act4/03_a4_neutralize_turrets", 4);
                let steps2: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps2, this.m_sys.MakeSpeechStep(n"dc_a4_rime_warn_01", n"rime", n"Escarcha", scnDialogLineType.Holocall, 15.72));
                this.m_sys.StartSpeechSequence(steps2, 0);
            }
            return true;
        }

        // 404 = Pilón Barrera 3 (Confrontación final con Escarcha)
        if kind == 404 {
            if qs.GetFact(n"dc_a4_ice3_down") > 0 {
                this.m_sys.ShowRelicBanner(n"dc_banner_a4_portal", "[REJILLA PROFUNDA] Portal abierto — Cruza hacia La Orilla de Ceniza");
                return true;
            }
            if qs.GetFact(n"dc_a4_rime_greeted") == 0 {
                qs.SetFact(n"dc_a4_rime_greeted", 1);
                let steps3: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps3, this.m_sys.MakeSpeechStep(n"dc_a4_rime_wall_01", n"rime", n"Escarcha", scnDialogLineType.Holocall, 12.78));
                this.m_sys.StartSpeechSequence(steps3, 510);
            } else {
                this.ShowRimeWallDialogHub();
            }
            return true;
        }

        // 405 = Portal de la Frontera -> La Orilla de Ceniza (loc 12 -> 13)
        if kind == 405 {
            if qs.GetFact(n"dc_a4_ice3_down") == 0 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_portal_locked", "[PORTAL SELLADO] Supera antes la tercera barrera de Escarcha");
                return true;
            }
            this.m_sys.PlaySfx(n"dc_sfx_ash_portal");
            this.m_sys.PrewarmAndTeleport(this.GetShoreSpawnPos(), this.GetShoreSpawnYaw(), 13, 502);
            return true;
        }

        // 406 = Hablar con Clara en La Orilla de Ceniza (loc 13)
        if kind == 406 {
            if qs.GetFact(n"dc_a4_clara_greeted") == 0 {
                qs.SetFact(n"dc_a4_clara_greeted", 1);
                this.m_sys.SyncUnlockedArchiveJournalEntries();
                let stepsC: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsC, this.m_sys.MakeSpeechStep(n"dc_a4_clara_01", n"clara", n"Clara", scnDialogLineType.Regular, 8.68));
                this.m_sys.StartSpeechSequence(stepsC, 520);
            } else {
                this.ShowClaraShoreDialogHub();
            }
            return true;
        }

        // 407 = Hablar con Mnemos dentro del búnker costero (loc 13)
        if kind == 407 {
            if qs.GetFact(n"dc_a4_mnemos_greeted") == 0 {
                qs.SetFact(n"dc_a4_mnemos_greeted", 1);
                this.m_sys.SyncUnlockedArchiveJournalEntries();
                let stepsM: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsM, this.m_sys.MakeSpeechStep(n"dc_a4_mnemos_01", n"mnemos", n"Mnemos", scnDialogLineType.Regular, 15.18));
                this.m_sys.StartSpeechSequence(stepsM, 530);
            } else {
                this.ShowMnemosBunkerDialogHub();
            }
            return true;
        }

        // 408 = Conmutador de Núcleo de 1984 (Elección de 3 Finales RPG)
        if kind == 408 {
            if qs.GetFact(n"dc_a4_switch_unlocked") == 0 && qs.GetFact(n"dc_act04_stage") < 7 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_banner_a4_bunker", "[ORILLA DE CENIZA] Habla primero con Mnemos junto al ventanal");
                return true;
            }
            this.ShowCoreSwitchDialogHub();
            return true;
        }

        // 409 = Terminal de Retorno Final 1986-X -> Kabuki
        if kind == 409 {
            if qs.GetFact(n"dc_act04_stage") < 8 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_switch_pending", "[ORILLA DE CENIZA] Acciona antes el Conmutador de Núcleo dentro del búnker");
                return true;
            }
            this.CompleteAct4InKabuki(player);
            return true;
        }

        return false;
    }

    // --- HUD Coaxial en Rejilla Profunda y Marcadores ---

    public final func SyncSimStimHudFromState(loc: Int32, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        if loc != 12 {
            this.m_sys.HideSimStimHud();
            return;
        }
        let ice1Down: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_ice1_down") > 0;
        let turretsDown: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_turrets_down") > 0;
        let ice2Down: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_ice2_down") > 0;
        let ice3Down: Bool = IsDefined(qs) && qs.GetFact(n"dc_a4_ice3_down") > 0;

        let badge: String = this.m_sys.GetLoc(n"dc_sim_a4_ice1_badge", "[HIELO 1/3]");
        let status: String = this.m_sys.GetLoc(n"dc_simstim_a4_ice1", "FASE 1/3 // ROMPER PUERTA 01");
        let detail: String = this.m_sys.GetLoc(n"dc_sim_a4_ice1_detail", "INYECTAR CUÑA PRE-ESCISIÓN EN PILÓN SUR");
        let alert: Bool = false;

        if ice3Down {
            badge = this.m_sys.GetLoc(n"dc_sim_a4_portal_badge", "[UMBRAL OK]");
            status = this.m_sys.GetLoc(n"dc_simstim_a4_portal", "NÚCLEO ABIERTO // CRUZAR PORTAL");
            detail = this.m_sys.GetLoc(n"dc_sim_a4_portal_detail", "CRUZA EL PORTAL BLANCO HACIA LA ORILLA");
        } else if ice2Down {
            badge = this.m_sys.GetLoc(n"dc_sim_a4_ice3_badge", "[HIELO 3/3]");
            status = this.m_sys.GetLoc(n"dc_simstim_a4_gate3", "AVISO: ESCARCHA EN BARRERA 03");
            detail = this.m_sys.GetLoc(n"dc_sim_a4_ice3_detail", "SOBRECARGAR PILÓN FINAL DE ESCARCHA");
            alert = true;
        } else if ice1Down && !turretsDown {
            badge = this.m_sys.GetLoc(n"dc_sim_a4_turrets_badge", "[TORRETAS]");
            status = this.m_sys.GetLoc(n"dc_simstim_a4_turrets", "ALERTA: TORRETAS HIELO NEGRO");
            detail = this.m_sys.GetLoc(n"dc_sim_a4_turrets_detail", "DERRIBAR TORRETAS O CAJA COAXIAL IZQUIERDA");
            alert = true;
        } else if ice1Down && turretsDown {
            badge = this.m_sys.GetLoc(n"dc_sim_a4_ice2_badge", "[HIELO 2/3]");
            status = this.m_sys.GetLoc(n"dc_simstim_a4_gate2", "TORRETAS OFF // ROMPER PUERTA 02");
            detail = this.m_sys.GetLoc(n"dc_sim_a4_ice2_detail", "ACTIVAR SEGUNDO PILÓN DEL VIADUCTO");
        }

        this.m_sys.SetSimStimHudState(
            true,
            n"hex",
            this.m_sys.GetLoc(n"dc_simstim_a4_hdr", "HEX // BUS PRE-ESCISIÓN [1984]"),
            badge,
            status,
            detail,
            this.m_sys.GetLoc(n"dc_sim_a4_sig", "ROM WARD + CUÑA 1984 // -480 M"),
            alert
        );
    }

    private final func SyncStageMappin(stage: Int32, loc: Int32, qs: ref<QuestsSystem>) -> Void {
        let qPath: String = "quests/side_quest/dead_channel_act4_quest";
        let pPath: String = "quests/side_quest/dead_channel_act4_quest/phase_act4";
        if stage <= 0 || stage >= 9 {
            this.m_sys.SyncObjectivePinLoop(0, qPath, pPath, "", "", this.AllPinPaths());
            this.m_sys.ClearMappin();
            return;
        }
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage);
        this.m_sys.SyncObjectivePinLoop(400 + stage, qPath, pPath, objPath, pinPath, this.AllPinPaths());

        if stage == 1 || loc == 0 {
            let kabukiPinPos: Vector4 = new Vector4(this.m_kabukiTermPos.X, this.m_kabukiTermPos.Y, this.m_kabukiTermPos.Z + 1.45, 1.00);
            this.m_sys.UpdateDynamicMappin(400 + stage, objPath, stage == 1, kabukiPinPos, n"dc_mappin_a4_kabuki", "Sarcófago 1986-X (Acto IV Final)");
            return;
        }
        if loc == 12 {
            if stage == 2 || qs.GetFact(n"dc_a4_ice1_down") == 0 {
                let g1: Vector4 = this.GetGate1TermPos();
                this.m_sys.UpdateDynamicMappin(402, objPath, false, new Vector4(g1.X, g1.Y, g1.Z + 1.65, 1.00), n"dc_mappin_a4_gate1", "Puerta Hielo Negro 1 (Hex)");
                return;
            }
            if stage == 3 {
                if qs.GetFact(n"dc_a4_turrets_down") == 0 {
                    let cb: Vector4 = this.GetCutoffBoxPos();
                    this.m_sys.UpdateDynamicMappin(403, objPath, false, new Vector4(cb.X, cb.Y, cb.Z + 1.55, 1.00), n"dc_mappin_a4_cutoff", "Caja Coaxial Izquierda (Apagar Torretas)");
                } else {
                    let g2: Vector4 = this.GetGate2TermPos();
                    this.m_sys.UpdateDynamicMappin(403, objPath, false, new Vector4(g2.X, g2.Y, g2.Z + 1.65, 1.00), n"dc_mappin_a4_gate2", "Puerta Hielo Negro 2");
                }
                return;
            }
            if qs.GetFact(n"dc_a4_ice3_down") == 0 {
                let g3: Vector4 = this.GetGate3TermPos();
                this.m_sys.UpdateDynamicMappin(404, objPath, false, new Vector4(g3.X, g3.Y, g3.Z + 1.65, 1.00), n"dc_mappin_a4_gate3", "Cortafuegos Final de Escarcha");
                return;
            }
            let pt: Vector4 = this.GetPortalPos();
            this.m_sys.UpdateDynamicMappin(404, objPath, false, new Vector4(pt.X, pt.Y, pt.Z + 2.00, 1.00), n"dc_mappin_a4_portal", "Portal de la Frontera -> Orilla de Ceniza");
            return;
        }
        if loc == 13 {
            if stage == 5 {
                let cPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_claraId, this.SafeShorePos(this.GetClaraBasePos()), 2.00);
                this.m_sys.UpdateDynamicMappin(405, objPath, false, new Vector4(cPos.X, cPos.Y, cPos.Z + 1.85, 1.00), n"dc_mappin_a4_clara", "Clara — Orilla de Ceniza");
                return;
            }
            if stage == 6 {
                let mPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_mnemosId, this.GetMnemosWorldPos(), 2.00);
                this.m_sys.UpdateDynamicMappin(406, objPath, false, new Vector4(mPos.X, mPos.Y, mPos.Z + 1.85, 1.00), n"dc_mappin_a4_mnemos", "Mnemos (Búnker Costero)");
                return;
            }
            if stage == 7 {
                let swPos: Vector4 = this.GetCoreSwitchWorldPos();
                this.m_sys.UpdateDynamicMappin(407, objPath, false, new Vector4(swPos.X, swPos.Y, swPos.Z + 1.65, 1.00), n"dc_mappin_a4_switch", "Conmutador de Núcleo 1984");
                return;
            }
            if stage == 8 {
                let exPos: Vector4 = this.SafeShorePos(this.GetExtractBasePos());
                this.m_sys.UpdateDynamicMappin(408, objPath, false, new Vector4(exPos.X, exPos.Y, exPos.Z + 1.65, 1.00), n"dc_mappin_a4_extract", "Terminal de Retorno -> Kabuki");
                return;
            }
        }
        this.m_sys.ClearMappin();
    }

    // --- Bucle Principal de Acto IV ---

    public final func Tick(player: ref<PlayerPuppet>, phoneOpen: Bool, fullGameplay: Bool) -> Float {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if !IsDefined(qs) {
            return 0.70;
        }

        let stage: Int32 = qs.GetFact(n"dc_act04_stage");
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let pPos: Vector4 = player.GetWorldPosition();

        if loc == 0 && this.m_sys.IsDialogActiveForOwner(n"dc_kabuki_terminal") && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) > 36.00 {
            this.m_sys.HideDialogChoices();
        }
        if loc == 12 && this.m_sys.IsDialogActiveForOwner(n"dc_act04_rime_wall") && this.m_sys.ComputeDistanceSq(pPos, this.GetGate3TermPos()) > 36.00 {
            this.m_sys.HideDialogChoices();
        }
        if loc == 13 && this.m_sys.IsDialogActiveForOwner(n"dc_act04_core_switch") && this.m_sys.ComputeDistanceSq(pPos, this.GetCoreSwitchWorldPos()) > 36.00 {
            this.m_sys.HideDialogChoices();
        }

        if qs.GetFact(n"dc_act04_done") > 0 {
            this.m_sys.HideSimStimHud();
            this.SyncStageMappin(9, loc, qs);
            if loc == 0 {
                this.EnsureKabukiBridgeSpawned(player);
                if !phoneOpen && !this.m_sys.IsUiBlockingWorldInput() && !this.m_sys.IsDialogActive() && !this.m_sys.IsSpeechBlockingWorldInteraction()
                    && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                    this.m_sys.ShowWorldInteraction(400, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                    return 0.16;
                }
            }
            this.m_sys.HideWorldInteraction();
            return loc == 0 ? 0.25 : 1.00;
        }

        if stage == 0 {
            if !fullGameplay || this.m_sys.m_sessionReadyTicks < 4 {
                return 0.70;
            }
            qs.SetFact(n"dc_act04_stage", 1);
            this.ActivateObjectiveStage(1, true);
            this.m_sys.ShowRelicBanner(n"dc_banner_a4_ready", "[CANAL MUERTO — ACTO IV] Cinta final 4 lista en el Terminal 1986-X");
            return 0.45;
        }

        if loc == 0 {
            this.EnsureKabukiBridgeSpawned(player);
            this.m_sys.HideSimStimHud();
        } else if loc == 12 {
            this.EnsureDeepGridProps(player, stage, qs);
            this.SyncSimStimHudFromState(loc, stage, qs);
        } else if loc == 13 {
            this.m_sys.HideSimStimHud();
            this.EnsureShorePropsAndActors(player, stage, qs);
        }

        this.SyncStageMappin(stage, loc, qs);

        if phoneOpen || this.m_sys.IsUiBlockingWorldInput() || this.m_sys.IsDialogActive() || this.m_sys.IsSpeechBlockingWorldInteraction() || this.m_sys.IsNativeInteractionHubBlocking() {
            this.m_sys.HideWorldInteraction();
            return 0.25;
        }

        if loc == 0 {
            if this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(400, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                return 0.14;
            }
        } else if loc == 12 {
            let g1Pos: Vector4 = this.GetGate1TermPos();
            if qs.GetFact(n"dc_a4_ice1_down") == 0 && this.m_sys.ComputeDistanceSq(pPos, g1Pos) <= 6.25 && AbsF(pPos.Z - g1Pos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(401, n"dc_hub_a4_gate1_title", "Terminal de Barrera Hielo Negro 01", n"dc_act_a4_gate1_breach", "Disparar Cuña Pre-Escisión con Hex", false);
                return 0.14;
            }
            let cbPos: Vector4 = this.GetCutoffBoxPos();
            if qs.GetFact(n"dc_a4_ice1_down") > 0 && qs.GetFact(n"dc_a4_turrets_down") == 0 && this.m_sys.ComputeDistanceSq(pPos, cbPos) <= 6.25 && AbsF(pPos.Z - cbPos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(402, n"dc_hub_a4_cutoff_title", "Caja Coaxial de Torretas", n"dc_act_a4_cutoff_pull", "Cortar corriente a torretas Hielo Negro", false);
                return 0.14;
            }
            let g2Pos: Vector4 = this.GetGate2TermPos();
            if qs.GetFact(n"dc_a4_ice1_down") > 0 && qs.GetFact(n"dc_a4_ice2_down") == 0 && this.m_sys.ComputeDistanceSq(pPos, g2Pos) <= 6.25 && AbsF(pPos.Z - g2Pos.Z) <= 2.40 {
                if qs.GetFact(n"dc_a4_turrets_down") == 0 {
                    this.m_sys.ShowWorldInteraction(403, n"dc_hub_a4_gate2_locked", "Terminal Barrera 02 [TORRETAS ACTIVAS]", n"dc_act_a4_gate2_locked", "Derriba las dos torretas o corta la caja coaxial izquierda", false);
                } else {
                    this.m_sys.ShowWorldInteraction(403, n"dc_hub_a4_gate2_title", "Terminal de Barrera Hielo Negro 02", n"dc_act_a4_gate2_breach", "Destruir segunda barrera con Hex", false);
                }
                return 0.14;
            }
            let g3Pos: Vector4 = this.GetGate3TermPos();
            if qs.GetFact(n"dc_a4_ice2_down") > 0 && qs.GetFact(n"dc_a4_ice3_down") == 0 && this.m_sys.ComputeDistanceSq(pPos, g3Pos) <= 6.25 && AbsF(pPos.Z - g3Pos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(404, n"dc_hub_a4_gate3_title", "Cortafuegos Final de Escarcha", n"dc_act_a4_gate3_talk", "Encarar a Escarcha ante la última barrera", true);
                return 0.14;
            }
            let ptPos: Vector4 = this.GetPortalPos();
            if this.m_sys.ComputeDistanceSq(pPos, ptPos) <= 9.00 && AbsF(pPos.Z - ptPos.Z) <= 2.60 {
                if qs.GetFact(n"dc_a4_ice3_down") == 0 {
                    this.m_sys.ShowWorldInteraction(405, n"dc_hub_a4_portal_locked", "Portal de la Frontera [SELLADO]", n"dc_act_a4_portal_locked", "Rompe antes la tercera barrera en el pilón norte", false);
                } else {
                    this.m_sys.ShowWorldInteraction(405, n"dc_hub_a4_portal_title", "Portal de la Frontera", n"dc_act_a4_portal_cross", "Cruzar hacia La Orilla de Ceniza", false);
                }
                return 0.14;
            }
        } else if loc == 13 {
            let cIntPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_claraId, this.SafeShorePos(this.GetClaraBasePos()), 2.00);
            if stage == 5 && this.m_sys.ComputeDistanceSq(pPos, cIntPos) <= 9.00 && AbsF(pPos.Z - cIntPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(406, n"dc_hub_a4_clara_title", "Clara — Eco en la Orilla", n"dc_act_a4_clara_talk", "Hablar con Clara", true);
                return 0.14;
            }
            let mIntPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_mnemosId, this.GetMnemosWorldPos(), 2.00);
            if stage == 6 && this.m_sys.ComputeDistanceSq(pPos, mIntPos) <= 9.00 && AbsF(pPos.Z - mIntPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(407, n"dc_hub_a4_mnemos_title", "Mnemos — Núcleo Soberano 1984", n"dc_act_a4_mnemos_talk", "Hablar con Mnemos", true);
                return 0.14;
            }
            let swIntPos: Vector4 = this.GetCoreSwitchWorldPos();
            if (stage == 6 || stage == 7) && this.m_sys.ComputeDistanceSq(pPos, swIntPos) <= 6.25 && AbsF(pPos.Z - swIntPos.Z) <= 2.40 {
                if qs.GetFact(n"dc_a4_switch_unlocked") == 0 && stage < 7 {
                    this.m_sys.ShowWorldInteraction(408, n"dc_hub_a4_switch_locked", "Conmutador 1984 [BLOQUEADO POR MNEMOS]", n"dc_act_a4_switch_locked", "Habla primero con Mnemos dentro del búnker", false);
                } else {
                    this.m_sys.ShowWorldInteraction(408, n"dc_hub_a4_switch_title", "Conmutador de Núcleo de 1984", n"dc_act_a4_switch_use", "Accionar el Conmutador de Núcleo (Decisión Final)", false);
                }
                return 0.14;
            }
            let exIntPos: Vector4 = this.SafeShorePos(this.GetExtractBasePos());
            if stage >= 7 && this.m_sys.ComputeDistanceSq(pPos, exIntPos) <= 7.84 && AbsF(pPos.Z - exIntPos.Z) <= 2.60 {
                if stage < 8 {
                    this.m_sys.ShowWorldInteraction(409, n"dc_hub_a4_extract_locked", "Terminal de Retorno [ESPERANDO VEREDICTO]", n"dc_act_a4_extract_locked", "Elige un desenlace en el Conmutador de Núcleo 1984", false);
                } else {
                    this.m_sys.ShowWorldInteraction(409, n"dc_hub_a4_extract_title", "Terminal de Retorno Final 1986-X", n"dc_act_a4_extract_kabuki", "Desconectar y regresar a Kabuki (Completar Acto IV)", false);
                }
                return 0.14;
            }
        }

        this.m_sys.HideWorldInteraction();
        return 0.22;
    }
}
