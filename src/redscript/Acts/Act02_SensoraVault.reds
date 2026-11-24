// ============================================================================
// Dead Channel (Canal Muerto) — Acto II: «La Pirámide Sensora»
// Subsuelo Sensora (Base Game 2.x, 0 ep1), Monitor SimStim 440x440,
// CCTV/Torreta por cable coaxial sin Wi-Fi, ROM de Hex, Giro #1 y Purga
// ============================================================================

module DeadChannel

public class DeadChannelAct02Handler extends IScriptable {
    private let m_sys: wref<DeadChannelSystem>;

    // Entidades del puente de Kabuki y complejo subterráneo Sensora
    private let m_kabukiTermId: EntityID;
    private let m_kabukiTermPos: Vector4;

    private let m_consoleId: EntityID;
    private let m_airlockDownId: EntityID;
    private let m_airlockUpId: EntityID;
    private let m_cam01Id: EntityID;
    private let m_cam02Id: EntityID;
    private let m_turretId: EntityID;
    private let m_vaultDoorId: EntityID;
    private let m_hexPedestalId: EntityID;
    private let m_vaultDeckId: EntityID;
    private let m_extractId: EntityID;
    private let m_hallLogoCover1Id: EntityID;
    private let m_hallLogoCover2Id: EntityID;

    private let m_sableCtrlId: EntityID;
    private let m_sableCtrlWsId: EntityID;
    private let m_sableVaultId: EntityID;
    private let m_sableVaultWsId: EntityID;
    private let m_genevaOfficerId: EntityID;
    private let m_genevaScoutId: EntityID;
    private let m_purge1Id: EntityID;
    private let m_purge2Id: EntityID;

    private let m_cam01Configured: Bool;
    private let m_cam02Configured: Bool;
    private let m_turretConfigured: Bool;
    private let m_turretCombatArmed: Bool;
    private let m_isViewingCamera: Bool;
    private let m_activeCamId: EntityID;

    private let m_hallCombatReady: Bool;
    private let m_hallEngaged: Bool;
    private let m_hallStartedAt: Float;

    private let m_vaultPurgeReady: Bool;
    private let m_vaultPurgeEngaged: Bool;
    private let m_vaultPurgeStartedAt: Float;
    private let m_ctrlDiagLogged: Bool;
    private let m_hallBarkPlayed: Bool;
    private let m_pendingVaultEntry: Bool;
    private let m_pendingVaultEntryAt: Float;
    private let m_vaultDiagLogged: Bool;
    private let m_vaultStreamWaitTicks: Int32;
    private let m_sableVaultCombatActive: Bool;
    private let m_sableVaultDisengagedAt: Float;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.m_kabukiTermId = new EntityID();
        this.m_kabukiTermPos = new Vector4(-1148.55, 1659.40, 22.80, 1.00);
        this.ResetRuntimeFlags();
    }

    private final func ResetRuntimeFlags() -> Void {
        this.m_consoleId = new EntityID();
        this.m_airlockDownId = new EntityID();
        this.m_airlockUpId = new EntityID();
        this.m_cam01Id = new EntityID();
        this.m_cam02Id = new EntityID();
        this.m_turretId = new EntityID();
        this.m_vaultDoorId = new EntityID();
        this.m_hexPedestalId = new EntityID();
        this.m_vaultDeckId = new EntityID();
        this.m_extractId = new EntityID();
        this.m_hallLogoCover1Id = new EntityID();
        this.m_hallLogoCover2Id = new EntityID();
        this.m_sableCtrlId = new EntityID();
        this.m_sableCtrlWsId = new EntityID();
        this.m_sableVaultId = new EntityID();
        this.m_sableVaultWsId = new EntityID();
        this.m_genevaOfficerId = new EntityID();
        this.m_genevaScoutId = new EntityID();
        this.m_purge1Id = new EntityID();
        this.m_purge2Id = new EntityID();

        this.m_cam01Configured = false;
        this.m_cam02Configured = false;
        this.m_turretConfigured = false;
        this.m_turretCombatArmed = false;
        this.m_isViewingCamera = false;
        this.m_activeCamId = new EntityID();

        this.m_hallCombatReady = false;
        this.m_hallEngaged = false;
        this.m_hallStartedAt = 0.00;
        this.m_vaultPurgeReady = false;
        this.m_vaultPurgeEngaged = false;
        this.m_vaultPurgeStartedAt = 0.00;
        this.m_ctrlDiagLogged = false;
        this.m_hallCoversLogged = false;
        this.m_hallBarkPlayed = false;
        this.m_pendingVaultEntry = false;
        this.m_pendingVaultEntryAt = 0.00;
        this.m_vaultDiagLogged = false;
        this.m_vaultStreamWaitTicks = 0;
        this.m_sableVaultCombatActive = false;
        this.m_sableVaultDisengagedAt = 0.00;
    }

    private let m_hallCoversLogged: Bool;

    public final func GetKabukiBridgeBasePos() -> Vector4 = new Vector4(-1148.55, 1659.40, 22.80, 1.00);

    // Sala Técnica (loc == 7, Z_floor ≈ -21.65, techo Z ≈ -17.65)
    public final func GetCtrlSpawnPos() -> Vector4 = new Vector4(-1434.80, 147.80, -21.65, 1.00);
    public final func GetCtrlSpawnYaw() -> Float = -70.00;
    public final func GetSableCtrlPos() -> Vector4 = new Vector4(-1430.40, 149.30, -21.65, 1.00);
    public final func GetSableCtrlYaw() -> Float = 100.00;
    public final func GetConsolePos() -> Vector4 = new Vector4(-1433.60, 150.35, -21.65, 1.00);
    public final func GetConsoleYaw() -> Float = 0.00;
    public final func GetAirlockDownPos() -> Vector4 = new Vector4(-1428.80, 152.40, -21.65, 1.00);
    public final func GetAirlockDownYaw() -> Float = 180.00;

    // Galería de Seguridad (loc == 8, Z_floor ≈ -26.65)
    public final func GetHallSpawnPos() -> Vector4 = new Vector4(-1405.80, 145.00, -26.65, 1.00);
    public final func GetHallSpawnYaw() -> Float = -90.00;
    public final func GetAirlockUpPos() -> Vector4 = new Vector4(-1408.40, 144.70, -26.65, 1.00);
    public final func GetCam01Pos() -> Vector4 = new Vector4(-1396.00, 154.50, -23.60, 1.00);
    public final func GetCam02Pos() -> Vector4 = new Vector4(-1358.00, 152.50, -23.60, 1.00);
    public final func GetTurretPos() -> Vector4 = new Vector4(-1374.00, 146.00, -26.65, 1.00);
    public final func GetGenevaOfficerPos() -> Vector4 = new Vector4(-1368.00, 144.50, -26.65, 1.00);
    public final func GetGenevaScoutPos() -> Vector4 = new Vector4(-1365.50, 148.50, -26.65, 1.00);
    public final func GetVaultDoorPos() -> Vector4 = new Vector4(-1337.20, 144.20, -26.65, 1.00);

    // Bóveda Criogénica Sensora (loc == 9; variante mikoshi_port_bottom: puente y anillo perimetral Z ≈ -26.65..-26.85)
    public final func GetVaultSpawnPos() -> Vector4 = new Vector4(-1320.00, 141.40, -26.65, 1.00);
    public final func GetVaultSpawnYaw() -> Float = -90.00;
    public final func GetSableVaultPos() -> Vector4 = new Vector4(-1316.30, 133.20, -26.85, 1.00);
    public final func GetSableVaultYaw() -> Float = -35.00;
    public final func GetHexPedestalPos() -> Vector4 = new Vector4(-1306.50, 141.10, -26.85, 1.00);
    public final func GetVaultDeckPos() -> Vector4 = new Vector4(-1315.00, 130.50, -26.85, 1.00);
    public final func GetPurge1Pos() -> Vector4 = new Vector4(-1315.20, 150.00, -26.85, 1.00);
    public final func GetPurge2Pos() -> Vector4 = new Vector4(-1312.60, 149.70, -26.85, 1.00);
    public final func GetExtractPos() -> Vector4 = new Vector4(-1310.00, 155.80, -26.85, 1.00);

    private final func SafeFloorPos(pos: Vector4, fallbackZ: Float) -> Vector4 {
        let safeZ: Float = this.m_sys.FindFloorZNear(pos, fallbackZ);
        return new Vector4(pos.X, pos.Y, safeZ, 1.00);
    }

    private final func SafeVaultFloorPos(pos: Vector4, fallbackZ: Float) -> Vector4 {
        let safeZ: Float = this.m_sys.FindFloorZInRange(pos, fallbackZ, 1.20, 2.00);
        return new Vector4(pos.X, pos.Y, safeZ, 1.00);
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
            "quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora/mp_a2_kabuki"
        ];
    }

    public final func CleanupEntities() -> Void {
        if IsDefined(this.m_sys) {
            this.m_sys.StopNpcWorkspotById(this.m_sableCtrlId);
            this.m_sys.StopNpcWorkspotById(this.m_sableVaultId);
            this.m_sys.HideSimStimHud();
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelKabukiBridge");
            ses.DespawnTagged(n"DeadChannelSensoraConsole");
            ses.DespawnTagged(n"DeadChannelSensoraAirlock");
            ses.DespawnTagged(n"DeadChannelSensoraAirlockUp");
            ses.DespawnTagged(n"DeadChannelSensoraCam01");
            ses.DespawnTagged(n"DeadChannelSensoraCam02");
            ses.DespawnTagged(n"DeadChannelSensoraTurret");
            ses.DespawnTagged(n"DeadChannelSensoraVaultDoor");
            ses.DespawnTagged(n"DeadChannelHexPedestal");
            ses.DespawnTagged(n"DeadChannelVaultDeck");
            ses.DespawnTagged(n"DeadChannelSensoraExtract");
            ses.DespawnTagged(n"DeadChannelSensoraLogoCover1");
            ses.DespawnTagged(n"DeadChannelSensoraLogoCover2");
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            des.DeleteTagged(n"DeadChannelSableSensoraCtrl");
            des.DeleteTagged(n"DeadChannelSableSensoraVault");
            des.DeleteTagged(n"DeadChannelGenevaOfficer");
            des.DeleteTagged(n"DeadChannelGenevaScout");
            des.DeleteTagged(n"DeadChannelGenevaPurge1");
            des.DeleteTagged(n"DeadChannelGenevaPurge2");
            des.DeleteTagged(n"DC_WS_A2_SableCtrl");
            des.DeleteTagged(n"DC_WS_A2_SableVault");
        }
        if IsDefined(this.m_sys) {
            this.m_sys.EnsureNpcImmortal(this.m_sableVaultId, false, n"DeadChannelSableAlly");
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
                "quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora/desc_a2_01",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/02_a2_control_brief/desc_a2_02",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/03_a2_simstim_cctv/desc_a2_03",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/04_a2_descend_hall/desc_a2_04",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/05_a2_security_patrol/desc_a2_05",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/06_a2_hex_rom_wire/desc_a2_06",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/07_a2_purge_squad/desc_a2_07",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/08_a2_extract_kabuki/desc_a2_08",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/desc_a2_done"
            ];
            for dp in descPaths {
                jm.ChangeEntryState(dp, "gameJournalQuestDescription", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            let objPaths: array<String> = [
                "quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/02_a2_control_brief",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/03_a2_simstim_cctv",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/04_a2_descend_hall",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/05_a2_security_patrol",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/06_a2_hex_rom_wire",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/07_a2_purge_squad",
                "quests/side_quest/dead_channel_act2_quest/phase_act2/08_a2_extract_kabuki"
            ];
            for op in objPaths {
                jm.ChangeEntryState(op, "gameJournalQuestObjective", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest/phase_act2", "gameJournalQuestPhase", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest", "gameJournalQuest", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
        }

        if IsDefined(qs) {
            qs.SetFact(n"dc_act02_stage", 0);
            qs.SetFact(n"dc_act02_done", 0);
            qs.SetFact(n"dc_a2_sable_greeted", 0);
            qs.SetFact(n"dc_a2_asked_simstim", 0);
            qs.SetFact(n"dc_a2_simstim_active", 0);
            qs.SetFact(n"dc_a2_cctv_checked", 0);
            qs.SetFact(n"dc_a2_turret_down", 0);
            qs.SetFact(n"dc_a2_hex_rom_taken", 0);
            qs.SetFact(n"dc_a2_hex_greeted", 0);
            qs.SetFact(n"dc_a2_asked_curse", 0);
            qs.SetFact(n"dc_a2_twist_known", 0);
            qs.SetFact(n"dc_a2_narr_entry", 0);
            qs.SetFact(n"dc_a2_narr_simstim", 0);
            qs.SetFact(n"dc_a2_narr_hall", 0);
            qs.SetFact(n"dc_a2_narr_vault", 0);
            qs.SetFact(n"dc_a2_narr_twist", 0);
            qs.SetFact(n"dc_a2_narr_outro", 0);
            qs.SetFact(n"dc_a2_sable_cam_hint", 0);
        }
    }

    private final func ResolveStageObjAndDesc(stage: Int32, out objPath: String, out descPath: String) -> Void {
        switch stage {
            case 1:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora/desc_a2_01";
                break;
            case 2:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/02_a2_control_brief";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/02_a2_control_brief/desc_a2_02";
                break;
            case 3:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/03_a2_simstim_cctv";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/03_a2_simstim_cctv/desc_a2_03";
                break;
            case 4:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/04_a2_descend_hall";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/04_a2_descend_hall/desc_a2_04";
                break;
            case 5:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/05_a2_security_patrol";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/05_a2_security_patrol/desc_a2_05";
                break;
            case 6:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/06_a2_hex_rom_wire";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/06_a2_hex_rom_wire/desc_a2_06";
                break;
            case 7:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/07_a2_purge_squad";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/07_a2_purge_squad/desc_a2_07";
                break;
            case 8:
                objPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/08_a2_extract_kabuki";
                descPath = "quests/side_quest/dead_channel_act2_quest/phase_act2/08_a2_extract_kabuki/desc_a2_08";
                break;
            default:
                objPath = "";
                descPath = "";
                break;
        }
    }

    private final func ResolveStagePinPath(stage: Int32) -> String {
        if stage == 1 {
            return "quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora/mp_a2_kabuki";
        }
        return "";
    }

    public final func ActivateObjectiveStage(stage: Int32, notify: Bool) -> Void {
        if !IsDefined(this.m_sys) || stage < 1 || stage > 8 {
            return;
        }
        let questPath: String = "quests/side_quest/dead_channel_act2_quest";
        let phasePath: String = "quests/side_quest/dead_channel_act2_quest/phase_act2";
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage);
        this.m_sys.ActivateObjectiveWithPin(200 + stage, questPath, phasePath, objPath, pinPath, descPath, this.AllPinPaths(), notify);
    }

    private final func AdvanceStage(qs: ref<QuestsSystem>, jm: ref<JournalManager>, prevObj: String, nextStage: Int32) -> Void {
        if IsDefined(qs) && qs.GetFact(n"dc_act02_stage") < nextStage {
            qs.SetFact(n"dc_act02_stage", nextStage);
            if IsDefined(jm) && NotEquals(prevObj, "") {
                jm.ChangeEntryState(prevObj, "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(nextStage, true);
        }
    }

    private final func PlayNarratorOnce(qs: ref<QuestsSystem>, factName: CName, eventName: CName, duration: Float) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(qs) || qs.GetFact(factName) > 0 {
            return;
        }
        qs.SetFact(factName, 1);
        let steps: array<ref<DeadChannelSpeechStep>>;
        ArrayPush(steps, this.m_sys.MakeSpeechStep(eventName, n"v_narr", n"V", scnDialogLineType.Regular, duration));
        this.m_sys.StartSpeechSequence(steps, 0);
    }

    // --- Hubs de Diálogo Nativos del Acto II ---

    public final func ShowSableCtrlDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a2_asked_simstim") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_sable_simstim", "¿Cómo enlazamos el conmutador SimStim bajo todo este blindaje de cobre?"), false, false));
            ArrayPush(optIds, 1);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_sable_go", "Baja hacia la esclusa del vestíbulo; yo limpio el pasillo por cable."), true, false));
        ArrayPush(optIds, 2);
        this.m_sys.PushDialogHub(n"dc_act02_sable_ctrl", this.m_sys.GetLoc(n"dc_speaker_sable", "Sable"), choices, optIds);
    }

    public final func ShowConsoleDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let simOn: Bool = IsDefined(qs) && qs.GetFact(n"dc_a2_simstim_active") > 0;
        let turretDown: Bool = IsDefined(qs) && qs.GetFact(n"dc_a2_turret_down") > 0;

        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;

        if !turretDown {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_con_turret", "[OBJETIVO] Pulso Kuang-0 — Apagar torreta del pasillo y desbloquear esclusa"), true, false));
            ArrayPush(optIds, 13);
        }

        ArrayPush(choices, this.m_sys.MakeDialogChoice(
            this.m_sys.GetLoc(n"dc_choice_a2_con_simstim", simOn ? "Desactivar / Conmutar monitor SimStim 440x440 de Sable" : "Conectar interruptor coaxial — Activar monitor SimStim de Sable"),
            false,
            false
        ));
        ArrayPush(optIds, 11);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_con_cctv", "Entrar en circuito cerrado CCTV (CAM-01 / CAM-02)"), false, false));
        ArrayPush(optIds, 12);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_con_crt", "Leer Archivo Analógico 1986-X en terminal local"), false, false));
        ArrayPush(optIds, 14);

        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_con_leave", "Desconectar cable de la consola"), false, false));
        ArrayPush(optIds, 15);

        this.m_sys.PushDialogHub(n"dc_act02_console", this.m_sys.GetLoc(n"dc_hub_a2_console_title", "Consola Coaxial de Sensora"), choices, optIds);
    }

    public final func ShowHexWireDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;

        if qs.GetFact(n"dc_a2_asked_curse") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_hex_curse", "Hex... ¿de verdad sigues consciente dentro de este cartucho?"), false, false));
            ArrayPush(optIds, 21);
        }
        if qs.GetFact(n"dc_a2_twist_known") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_hex_twist", "[GIRO] Koga vio un corte de 4 horas en mi cabeza... ¿Qué borró Ginebra?"), true, false));
            ArrayPush(optIds, 22);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a2_hex_unplug", "Juro borrar tu ROM al terminar. Desenchufar cartucho y escapar."), true, false));
        ArrayPush(optIds, 23);

        this.m_sys.PushDialogHub(n"dc_act02_hex_wire", this.m_sys.GetLoc(n"dc_speaker_hex", "Hex"), choices, optIds);
    }

    public final func ReopenDialogHub(ownerTag: CName) -> Void {
        if Equals(ownerTag, n"dc_act02_sable_ctrl") {
            this.ShowSableCtrlDialogHub();
        } else if Equals(ownerTag, n"dc_act02_console") {
            this.ShowConsoleDialogHub();
        } else if Equals(ownerTag, n"dc_act02_hex_wire") {
            this.ShowHexWireDialogHub();
        }
    }

    public final func HandleDialogOption(ownerTag: CName, optionId: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let steps: array<ref<DeadChannelSpeechStep>>;

        if Equals(ownerTag, n"dc_act02_sable_ctrl") {
            if optionId == 1 {
                qs.SetFact(n"dc_a2_asked_simstim", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_zero_ask_simstim", n"player", n"Cero", scnDialogLineType.Regular, 4.08));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_ctrl_plan", n"sable", n"Sable", scnDialogLineType.Regular, 12.36));
                this.m_sys.StartSpeechSequence(steps, 301);
                return true;
            }
            if optionId == 2 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_zero_start_op", n"player", n"Cero", scnDialogLineType.Regular, 4.12));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_ctrl_go", n"sable", n"Sable", scnDialogLineType.Regular, 10.76));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_rime_wire_ready", n"rime", n"Escarcha", scnDialogLineType.Holocall, 10.44));
                this.m_sys.StartSpeechSequence(steps, 302);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act02_console") {
            if optionId == 11 {
                let nextVal: Int32 = qs.GetFact(n"dc_a2_simstim_active") > 0 ? 0 : 1;
                qs.SetFact(n"dc_a2_simstim_active", nextVal);
                this.m_sys.PlaySfx(n"dc_sfx_simstim_click");
                this.SyncSimStimHudFromState(player, 7, qs.GetFact(n"dc_act02_stage"), qs);
                if nextVal > 0 {
                    this.m_sys.ShowRelicBanner(n"dc_banner_a2_simstim_on", "[SIMSTIM 440x440] Enlace óptico de Sable acoplado por cable coaxial");
                    this.m_sys.SyncUnlockedArchiveJournalEntries();
                    if qs.GetFact(n"dc_a2_turret_down") > 0 {
                        this.PlayNarratorOnce(qs, n"dc_a2_narr_simstim", n"dc_narr_a2_simstim", 13.24);
                    }
                } else {
                    this.m_sys.ShowRelicBanner(n"dc_banner_a2_simstim_off", "[SIMSTIM] Canal óptico en pausa");
                }
                return true;
            }
            if optionId == 12 {
                if qs.GetFact(n"dc_a2_simstim_active") == 0 {
                    qs.SetFact(n"dc_a2_simstim_active", 1);
                    this.m_sys.SyncUnlockedArchiveJournalEntries();
                }
                qs.SetFact(n"dc_a2_cctv_checked", 1);
                this.TakeOverAct02Camera(game);
                return true;
            }
            if optionId == 13 {
                this.DisableAct02TurretNow();
                qs.SetFact(n"dc_a2_turret_down", 1);
                if qs.GetFact(n"dc_a2_simstim_active") == 0 {
                    qs.SetFact(n"dc_a2_simstim_active", 1);
                }
                this.m_sys.PlaySfx(n"dc_sfx_relay_surge");
                if IsDefined(ts) && IsDefined(player) && ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_SensoraOverrideKey")) == 0 {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_SensoraOverrideKey"), 1);
                }
                this.m_sys.ShowRelicBanner(n"dc_banner_a2_turret_off", "[KUANG-0] Torreta del corredor apagada — Esclusa inferior desbloqueada");
                if qs.GetFact(n"dc_act02_stage") <= 2 && IsDefined(jm) {
                    jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest/phase_act2/02_a2_control_brief", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                }
                this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/03_a2_simstim_cctv", 4);
                this.m_sys.SyncUnlockedArchiveJournalEntries();
                this.SyncSimStimHudFromState(player, 7, qs.GetFact(n"dc_act02_stage"), qs);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_rime_turret_down", n"rime", n"Escarcha", scnDialogLineType.Holocall, 10.32));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_simstim_clear", n"sable", n"Sable", scnDialogLineType.Holocall, 10.28));
                this.m_sys.StartSpeechSequence(steps, 0);
                return true;
            }
            if optionId == 14 {
                this.m_sys.OpenCrtArchiveTerminal(11, n"None", n"None", 0.00);
                return true;
            }
            if optionId == 15 {
                this.m_sys.m_interactionGuardUntil = EngineTime.ToFloat(GameInstance.GetSimTime(game)) + 0.45;
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act02_hex_wire") {
            if optionId == 21 {
                qs.SetFact(n"dc_a2_asked_curse", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_zero_ask_curse", n"player", n"Cero", scnDialogLineType.Regular, 4.04));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_hex_ans_curse", n"hex", n"Hex", scnDialogLineType.Holocall, 13.62));
                this.m_sys.StartSpeechSequence(steps, 331);
                return true;
            }
            if optionId == 22 {
                qs.SetFact(n"dc_a2_twist_known", 1);
                this.m_sys.SyncUnlockedArchiveJournalEntries();
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_zero_ask_twist", n"player", n"Cero", scnDialogLineType.Regular, 8.32));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_hex_ans_twist", n"hex", n"Hex", scnDialogLineType.Holocall, 17.28));
                this.m_sys.StartSpeechSequence(steps, 332);
                return true;
            }
            if optionId == 23 {
                qs.SetFact(n"dc_a2_twist_known", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_zero_promise_burn", n"player", n"Cero", scnDialogLineType.Regular, 4.98));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_hex_signoff", n"hex", n"Hex", scnDialogLineType.Holocall, 9.46));
                this.m_sys.StartSpeechSequence(steps, 333);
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
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;

        if actionId == 301 {
            if qs.GetFact(n"dc_act02_stage") == 2 {
                this.ShowSableCtrlDialogHub();
            }
            return;
        }
        if actionId == 302 {
            qs.SetFact(n"dc_a2_sable_greeted", 0);
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/02_a2_control_brief", 3);
            return;
        }
        if actionId == 330 || actionId == 331 || actionId == 332 {
            if qs.GetFact(n"dc_act02_stage") == 6 {
                this.ShowHexWireDialogHub();
            }
            return;
        }
        if actionId == 333 {
            qs.SetFact(n"dc_a2_hex_greeted", 0);
            this.m_sys.PlaySfx(n"dc_sfx_vault_alarm");
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/06_a2_hex_rom_wire", 7);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            if IsDefined(player) {
                this.EnsureVaultPropsAndActors(player, 7, qs);
                this.TriggerVaultPurgeCombat(player);
                this.SyncSimStimHudFromState(player, 9, 7, qs);
            }
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_geneva_purge_bark", n"geneva", n"Purga Ginebra", scnDialogLineType.Regular, 7.38));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_vault_warn", n"sable", n"Sable", scnDialogLineType.Regular, 8.82));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_narr_a2_twist", n"v_narr", n"V", scnDialogLineType.Regular, 13.56));
            this.m_sys.StartSpeechSequence(steps, 0);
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
        if postActionId == 301 {
            this.m_ctrlDiagLogged = false;
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a2_ready", "[CANAL MUERTO — ACTO II] Sala Técnica de la Pirámide Sensora");
            this.PlayNarratorOnce(qs, n"dc_a2_narr_entry", n"dc_narr_a2_entry", 15.40);
        } else if postActionId == 302 {
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/04_a2_descend_hall", 5);
            this.PlayNarratorOnce(qs, n"dc_a2_narr_hall", n"dc_narr_a2_hall", 14.20);
        } else if postActionId == 303 {
            this.m_vaultDiagLogged = false;
            this.m_vaultStreamWaitTicks = 0;
            this.PlayNarratorOnce(qs, n"dc_a2_narr_vault", n"dc_narr_a2_vault", 13.88);
        } else if postActionId == 306 {
            this.PlayNarratorOnce(qs, n"dc_a2_narr_outro", n"dc_narr_a2_outro", 15.64);
        }
    }

    // --- Circuito Cerrado CCTV y Torreta Kuang-0 ---

    public final func IsAct02Camera(id: EntityID) -> Bool {
        return EntityID.IsDefined(id) && (Equals(id, this.m_cam01Id) || Equals(id, this.m_cam02Id));
    }

    public final func IsAct02Turret(id: EntityID) -> Bool {
        return EntityID.IsDefined(id) && Equals(id, this.m_turretId);
    }

    public final func PopulateAct02CameraChain(out chain: array<SWidgetPackage>, activeId: EntityID) -> Void {
        ArrayClear(chain);
        if !IsDefined(this.m_sys) {
            return;
        }
        if EntityID.IsDefined(this.m_cam01Id) {
            let cd1: ref<ControlledDeviceData> = new ControlledDeviceData();
            cd1.m_isActive = Equals(activeId, this.m_cam01Id);
            let p1: SWidgetPackage;
            p1.displayName = this.m_sys.GetLoc(n"dc_cam_a2_hall", "CAM-01 // GALERÍA SEGURIDAD");
            p1.ownerID = CreatePersistentID(this.m_cam01Id, n"controller");
            p1.ownerIDClassName = n"SurveillanceCameraControllerPS";
            p1.customData = cd1;
            p1.libraryID = n"device";
            ArrayPush(chain, p1);
        }
        if EntityID.IsDefined(this.m_cam02Id) {
            let cd2: ref<ControlledDeviceData> = new ControlledDeviceData();
            cd2.m_isActive = Equals(activeId, this.m_cam02Id);
            let p2: SWidgetPackage;
            p2.displayName = this.m_sys.GetLoc(n"dc_cam_a2_vault", "CAM-02 // TORRETA KUANG-0");
            p2.ownerID = CreatePersistentID(this.m_cam02Id, n"controller");
            p2.ownerIDClassName = n"SurveillanceCameraControllerPS";
            p2.customData = cd2;
            p2.libraryID = n"device";
            ArrayPush(chain, p2);
        }
    }

    private final func TakeOverAct02Camera(game: GameInstance) -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) {
            return;
        }
        let targetId: EntityID = EntityID.IsDefined(this.m_cam01Id) ? this.m_cam01Id : this.m_cam02Id;
        if !EntityID.IsDefined(targetId) {
            return;
        }
        let camObj: ref<SurveillanceCamera> = GameInstance.FindEntityByID(game, targetId) as SurveillanceCamera;
        if IsDefined(camObj) && IsDefined(camObj.GetDevicePS()) {
            camObj.GetDevicePS().DcConfigureSecurityCamera();
            let act: ref<ToggleTakeOverControl> = camObj.GetDevicePS().DcBuildTakeOverAction();
            TakeOverControlSystem.RequestTakeControl(camObj, act);
        }
    }

    public final func OnCameraTakenOver(camId: EntityID) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        this.m_isViewingCamera = true;
        this.m_activeCamId = camId;
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        qs.SetFact(n"dc_a2_cctv_checked", 1);
        this.SyncSimStimHudFromState(player, 7, qs.GetFact(n"dc_act02_stage"), qs);
        if qs.GetFact(n"dc_a2_sable_cam_hint") == 0 && qs.GetFact(n"dc_a2_turret_down") == 0 && !this.m_sys.m_isPlayingDialogueSequence {
            qs.SetFact(n"dc_a2_sable_cam_hint", 1);
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_simstim_cam", n"sable", n"Sable", scnDialogLineType.Holocall, 11.80));
            this.m_sys.StartSpeechSequence(steps, 0);
        }
    }

    public final func OnCameraReleased() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        this.m_isViewingCamera = false;
        this.m_activeCamId = new EntityID();
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        this.SyncSimStimHudFromState(player, loc, qs.GetFact(n"dc_act02_stage"), qs);
    }

    private final func DisableAct02TurretNow() -> Void {
        if !IsDefined(this.m_sys) || !EntityID.IsDefined(this.m_turretId) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let turret: ref<SecurityTurret> = GameInstance.FindEntityByID(game, this.m_turretId) as SecurityTurret;
        if IsDefined(turret) {
            let ps: ref<SecurityTurretControllerPS> = turret.GetDevicePS() as SecurityTurretControllerPS;
            if IsDefined(ps) {
                ps.DcDisableSecurityTurret();
            }
        }
    }

    public final func OnTurretSubverted() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        if qs.GetFact(n"dc_a2_turret_down") > 0 {
            return;
        }
        qs.SetFact(n"dc_a2_turret_down", 1);
        this.DisableAct02TurretNow();
        this.m_sys.PlaySfx(n"dc_sfx_relay_surge");
        this.m_sys.ShowRelicBanner(n"dc_banner_a2_turret_off", "[KUANG-0] Torreta del corredor apagada — Paso despejado");
        this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/03_a2_simstim_cctv", 4);
        this.m_sys.SyncUnlockedArchiveJournalEntries();
    }

    // --- Finalización en Kabuki y Recompensa ---

    private final func CompleteAct2InKabuki(player: ref<PlayerPuppet>) -> Void {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);

        this.m_sys.HideSimStimHud();
        if qs.GetFact(n"dc_act02_done") == 0 {
            qs.SetFact(n"dc_act02_done", 1);
            qs.SetFact(n"dc_act02_stage", 9);

            if qs.GetFact(n"dc_act02_rewarded") == 0 {
                qs.SetFact(n"dc_act02_rewarded", 1);
                if IsDefined(ts) && IsDefined(player) {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.money"), 2800);
                    this.m_sys.GiveItemDelayed(t"Items.Preset_Achilles_DeadChannel", 1, 1.15);
                }
                let xpEvt: ref<ExperiencePointsEvent> = new ExperiencePointsEvent();
                xpEvt.amount = 1100;
                xpEvt.type = gamedataProficiencyType.Level;
                xpEvt.isDebug = false;
                player.QueueEvent(xpEvt);
            }

            if IsDefined(jm) {
                this.m_sys.DeactivateJournalPinList(this.AllPinPaths());
                jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest/phase_act2/08_a2_extract_kabuki", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest/phase_act2/desc_a2_done", "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest", "gameJournalQuest", gameJournalEntryState.Succeeded, JournalNotifyOption.Notify);
            }
            this.m_sys.ClearMappin();
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a2_done", "[CANAL MUERTO] Acto II completado (+2.800 €$ y «Cortafuegos de Hex»)");
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, 306);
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
        if qs.GetFact(n"dc_act02_done") > 0 {
            qs.SetFact(n"dc_act02_rewarded", 1);
            this.CleanupEntities();
            this.ResetJournalAndFacts();
            qs.SetFact(n"dc_act02_stage", 1);
            this.ActivateObjectiveStage(1, false);
        }
        if qs.GetFact(n"dc_act02_stage") < 2 {
            qs.SetFact(n"dc_act02_stage", 2);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_act2_quest/phase_act2/01_a2_kabuki_sensora", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(2, true);
        }
        this.m_sys.PrewarmAndTeleport(this.GetCtrlSpawnPos(), this.GetCtrlSpawnYaw(), 7, 301);
        return true;
    }

    public final func HandleInteraction(kind: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !IsDefined(qs) {
            return false;
        }

        // 200 = Archivo 1986-X en Kabuki cuando Acto I está terminado (hub multifase Acto II / Acto I / CRT)
        if kind == 200 {
            this.m_sys.ShowKabukiTerminalHub(true, qs.GetFact(n"dc_act02_done") > 0 || qs.GetFact(n"dc_act02_stage") >= 2);
            return true;
        }

        // 201 = Hablar con Sable en Sala Técnica de Sensora (loc 7)
        if kind == 201 {
            if qs.GetFact(n"dc_a2_sable_greeted") == 0 {
                qs.SetFact(n"dc_a2_sable_greeted", 1);
                let steps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_ctrl_01", n"sable", n"Sable", scnDialogLineType.Regular, 12.74));
                this.m_sys.StartSpeechSequence(steps, 301);
            } else {
                this.ShowSableCtrlDialogHub();
            }
            return true;
        }

        // 202 = Consola Coaxial de Pared en Sala Técnica (loc 7)
        if kind == 202 {
            this.ShowConsoleDialogHub();
            return true;
        }

        // 203 = Esclusa de Bajada -> Galería de Seguridad (loc 7 -> 8)
        if kind == 203 {
            let curSt: Int32 = qs.GetFact(n"dc_act02_stage");
            if curSt < 4 && qs.GetFact(n"dc_a2_turret_down") == 0 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                if curSt <= 2 {
                    this.m_sys.ShowRelicBanner(n"dc_msg_turret_lock_s2", "[ESCLUSA BLOQUEADA] Habla con Sable o usa la Consola Coaxial verde (pared norte) para apagar la torreta");
                } else {
                    this.m_sys.ShowRelicBanner(n"dc_msg_turret_lock_s3", "[ESCLUSA BLOQUEADA] Sigue el marcador amarillo hasta la Consola Coaxial (pared norte) -> Pulso Kuang-0");
                }
                this.SyncStageMappin(curSt, 7, qs);
                return true;
            }
            this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
            this.m_sys.PrewarmAndTeleport(this.GetHallSpawnPos(), this.GetHallSpawnYaw(), 8, 302);
            return true;
        }

        // 204 = Esclusa de Subida -> Regresar a Sala Técnica (loc 8 -> 7)
        if kind == 204 {
            this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
            this.m_sys.PrewarmAndTeleport(new Vector4(-1427.40, 150.50, -21.65, 1.00), 177.60, 7, 0);
            return true;
        }

        // 205 = Mamparo Criogénico -> Bóveda Criogénica Sensora (loc 8 -> 9)
        if kind == 205 {
            if qs.GetFact(n"dc_act02_stage") < 6 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_hall_lock", "[MAMPARO SELLADO] Neutraliza a los guardias de División Ginebra en la galería");
                return true;
            }
            this.m_sys.SetMikoshiVaultVariantActive(true);
            this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
            if this.m_sys.HasStaticFloorNear(this.GetVaultSpawnPos(), -26.65, 1.50, 1.50) {
                this.m_pendingVaultEntry = false;
                this.m_sys.PrewarmAndTeleport(this.GetVaultSpawnPos(), this.GetVaultSpawnYaw(), 9, 303);
            } else {
                this.m_pendingVaultEntry = true;
                this.m_pendingVaultEntryAt = EngineTime.ToFloat(GameInstance.GetSimTime(game));
                this.m_sys.ShowRelicBanner(n"dc_msg_vault_streaming", "[MAMPARO CRIOGÉNICO] Despresurizando cámara Sensora...");
            }
            return true;
        }

        // 206 = Recoger Cartucho ROM de Hex del Pedestal Criogénico (loc 9)
        if kind == 206 {
            if qs.GetFact(n"dc_a2_hex_rom_taken") == 0 {
                qs.SetFact(n"dc_a2_hex_rom_taken", 1);
                if IsDefined(ts) && ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_HexRomCartridge")) == 0 {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_HexRomCartridge"), 1);
                }
                let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
                if IsDefined(ses) {
                    ses.DespawnTagged(n"DeadChannelHexPedestal");
                }
                this.m_hexPedestalId = new EntityID();
                this.m_sys.PlaySfx(n"dc_sfx_thermal_print");
                this.m_sys.ShowRelicBanner(n"dc_banner_a2_hex_pulled", "[HEX ROM] Cartucho frío asegurado — Conéctalo a la cubierta de pared");
                this.SyncSimStimHudFromState(player, 9, qs.GetFact(n"dc_act02_stage"), qs);
            }
            return true;
        }

        // 207 = Conectar Cartucho ROM de Hex en Cubierta de Bóveda (loc 9)
        if kind == 207 {
            if qs.GetFact(n"dc_a2_hex_rom_taken") == 0 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_need_hex_rom", "[SIN CARTUCHO] Recoge primero el cartucho ROM de Hex en el pedestal criogénico");
                return true;
            }
            if qs.GetFact(n"dc_a2_hex_greeted") == 0 {
                qs.SetFact(n"dc_a2_hex_greeted", 1);
                this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
                let steps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_hex_wake_01", n"hex", n"Hex", scnDialogLineType.Holocall, 11.04));
                this.m_sys.StartSpeechSequence(steps, 330);
            } else {
                this.ShowHexWireDialogHub();
            }
            return true;
        }

        // 208 = Conducto de Extracción -> Regresar al Puente de Kabuki (loc 9 -> 0)
        if kind == 208 {
            if qs.GetFact(n"dc_act02_stage") < 8 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_purge_lock", "[EXTRACCIÓN BLOQUEADA] Abate al escuadrón de purga de Ginebra antes de desconectarte");
                return true;
            }
            this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
            this.CompleteAct2InKabuki(player);
            return true;
        }

        return false;
    }

    // --- Despliegue Determinista de Escenarios ---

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

    private final func EnsureCamerasAndTurretSpawned(loc: Int32, qs: ref<QuestsSystem>) -> Void {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return;
        }

        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_cam01Id) {
            ses.DespawnTagged(n"DeadChannelSensoraCam01");
            this.m_cam01Configured = false;
            this.m_cam01Id = this.m_sys.SpawnStaticPropEx(
                r"base\\gameplay\\devices\\security_systems\\surveillance_cameras\\surveillance_camera.ent",
                n"appearances_camera_wall_old",
                this.GetCam01Pos(),
                -18.00,
                -45.00,
                n"DeadChannelSensoraCam01"
            );
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_cam02Id) {
            ses.DespawnTagged(n"DeadChannelSensoraCam02");
            this.m_cam02Configured = false;
            this.m_cam02Id = this.m_sys.SpawnStaticPropEx(
                r"base\\gameplay\\devices\\security_systems\\surveillance_cameras\\surveillance_camera.ent",
                n"appearances_camera_wall_old",
                this.GetCam02Pos(),
                -20.00,
                -145.00,
                n"DeadChannelSensoraCam02"
            );
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_turretId) {
            ses.DespawnTagged(n"DeadChannelSensoraTurret");
            this.m_turretConfigured = false;
            this.m_turretCombatArmed = false;
            let tPos: Vector4 = this.SafeFloorPos(this.GetTurretPos(), -26.65);
            this.m_turretId = this.m_sys.SpawnStaticPropEx(
                r"base\\gameplay\\devices\\security_systems\\security_turret\\security_turret_1_nav.ent",
                n"security_turret_1_default",
                tPos,
                0.00,
                90.00,
                n"DeadChannelSensoraTurret"
            );
        }

        if !this.m_cam01Configured && EntityID.IsDefined(this.m_cam01Id) && ses.IsSpawned(this.m_cam01Id) {
            let c1: ref<SurveillanceCamera> = GameInstance.FindEntityByID(game, this.m_cam01Id) as SurveillanceCamera;
            if IsDefined(c1) && IsDefined(c1.GetDevicePS()) {
                c1.GetDevicePS().DcConfigureSecurityCamera();
                this.m_cam01Configured = true;
            }
        }
        if !this.m_cam02Configured && EntityID.IsDefined(this.m_cam02Id) && ses.IsSpawned(this.m_cam02Id) {
            let c2: ref<SurveillanceCamera> = GameInstance.FindEntityByID(game, this.m_cam02Id) as SurveillanceCamera;
            if IsDefined(c2) && IsDefined(c2.GetDevicePS()) {
                c2.GetDevicePS().DcConfigureSecurityCamera();
                this.m_cam02Configured = true;
            }
        }

        if EntityID.IsDefined(this.m_turretId) && ses.IsSpawned(this.m_turretId) {
            let turret: ref<SecurityTurret> = GameInstance.FindEntityByID(game, this.m_turretId) as SecurityTurret;
            if IsDefined(turret) && IsDefined(turret.GetDevicePS()) {
                let ps: ref<SecurityTurretControllerPS> = turret.GetDevicePS() as SecurityTurretControllerPS;
                if IsDefined(ps) {
                    if qs.GetFact(n"dc_a2_turret_down") > 0 {
                        if ps.IsON() {
                            ps.DcDisableSecurityTurret();
                        }
                    } else if !ps.IsON() || turret.IsDead() {
                        this.OnTurretSubverted();
                    } else if loc == 8 && !this.m_turretCombatArmed {
                        ps.DcConfigureSecurityTurret(true);
                        this.m_turretCombatArmed = true;
                    } else if !this.m_turretConfigured {
                        ps.DcConfigureSecurityTurret(false);
                        this.m_turretConfigured = true;
                    }
                }
            }
        }
    }

    public final func EnsureControlRoomPropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_consoleId) {
                ses.DespawnTagged(n"DeadChannelSensoraConsole");
                this.m_consoleId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_sensora_wiring_console.ent",
                    this.SafeFloorPos(this.GetConsolePos(), -21.65),
                    this.GetConsoleYaw(),
                    n"DeadChannelSensoraConsole"
                );
            }
            if EntityID.IsDefined(this.m_airlockDownId) {
                ses.DespawnTagged(n"DeadChannelSensoraAirlock");
                this.m_airlockDownId = new EntityID();
            } else {
                ses.DespawnTagged(n"DeadChannelSensoraAirlock");
            }
        }

        if stage <= 3 {
            let sPos: Vector4 = this.SafeFloorPos(this.GetSableCtrlPos(), -21.65);
            if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableCtrlWsId) {
                this.m_sableCtrlWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_sable_clinic.ent", sPos, this.GetSableCtrlYaw(), n"DC_WS_A2_SableCtrl");
            }
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_sableCtrlId) {
                this.m_sableCtrlId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Sable", sPos, this.GetSableCtrlYaw(), n"DeadChannelSableSensoraCtrl", n"default");
            }
            this.m_sys.EnsureNpcInWorkspot(this.m_sableCtrlId, this.m_sableCtrlWsId, n"sable_clinic");
            this.m_sys.RefreshAmbientNpcPresence(this.m_sableCtrlId, n"sable", player);
        } else if EntityID.IsDefined(this.m_sableCtrlId) {
            let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
            if IsDefined(des) {
                des.DeleteTagged(n"DeadChannelSableSensoraCtrl");
                des.DeleteTagged(n"DC_WS_A2_SableCtrl");
            }
            this.m_sableCtrlId = new EntityID();
            this.m_sableCtrlWsId = new EntityID();
        }

        this.EnsureCamerasAndTurretSpawned(7, qs);

        if !this.m_ctrlDiagLogged && IsDefined(player) {
            this.m_ctrlDiagLogged = true;
            let pp: Vector4 = player.GetWorldPosition();
            let cLog: Vector4 = this.SafeFloorPos(this.GetConsolePos(), -21.65);
            let aLog: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
            let sLog: Vector4 = this.GetLiveNpcPosOrFallback(this.m_sableCtrlId, this.SafeFloorPos(this.GetSableCtrlPos(), -21.65), 1.20);
            FTLog("[DeadChannel][Act2] CtrlRoom stage=" + ToString(stage)
                + " pZ=" + FloatToStringPrec(pp.Z, 2)
                + " sZ=" + FloatToStringPrec(sLog.Z, 2)
                + " cZ=" + FloatToStringPrec(cLog.Z, 2)
                + " aZ=" + FloatToStringPrec(aLog.Z, 2));
        }
    }

    public final func EnsureHallPropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if EntityID.IsDefined(this.m_airlockUpId) {
                ses.DespawnTagged(n"DeadChannelSensoraAirlockUp");
                this.m_airlockUpId = new EntityID();
            }
            if EntityID.IsDefined(this.m_vaultDoorId) {
                ses.DespawnTagged(n"DeadChannelSensoraVaultDoor");
                this.m_vaultDoorId = new EntityID();
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_hallLogoCover1Id) {
                ses.DespawnTagged(n"DeadChannelSensoraLogoCover1");
                let pillarHit: Vector4;
                let gotPillar: Bool = this.m_sys.FindWallHitAlongRay(
                    new Vector4(-1406.50, 147.20, -24.75, 1.00),
                    new Vector4(-1400.00, 147.20, -24.75, 1.00),
                    pillarHit
                );
                let pillarX: Float = gotPillar ? pillarHit.X : -1403.50;
                this.m_hallLogoCover1Id = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_sensora_pillar_cover.ent",
                    new Vector4(pillarX - 0.18, 147.25, -26.65, 1.00),
                    -90.00,
                    n"DeadChannelSensoraLogoCover1"
                );
                if !this.m_hallCoversLogged {
                    FTLog("[DeadChannel][Act2] LogoCover1 rayHit=" + ToString(gotPillar) + " pillarX=" + FloatToStringPrec(pillarX, 2));
                }
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_hallLogoCover2Id) {
                ses.DespawnTagged(n"DeadChannelSensoraLogoCover2");
                let fasciaHit: Vector4;
                let gotFascia: Bool = this.m_sys.FindWallHitAlongRay(
                    new Vector4(-1387.50, 142.00, -21.85, 1.00),
                    new Vector4(-1387.50, 128.00, -21.85, 1.00),
                    fasciaHit
                );
                let fasciaY: Float = gotFascia ? fasciaHit.Y : 136.20;
                this.m_hallLogoCover2Id = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_sensora_fascia_cover.ent",
                    new Vector4(-1387.50, fasciaY + 0.35, -22.70, 1.00),
                    0.00,
                    n"DeadChannelSensoraLogoCover2"
                );
                if !this.m_hallCoversLogged {
                    this.m_hallCoversLogged = true;
                    FTLog("[DeadChannel][Act2] LogoCover2 rayHit=" + ToString(gotFascia) + " fasciaY=" + FloatToStringPrec(fasciaY, 2));
                }
            } else {
                this.m_hallCoversLogged = true;
            }
        }
        this.EnsureCamerasAndTurretSpawned(8, qs);

        if stage <= 5 && IsDefined(des) && des.IsReady() {
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_genevaOfficerId) && !this.m_hallCombatReady {
                this.m_genevaOfficerId = this.m_sys.SpawnDynamicNpc(
                    t"Character.DeadChannel_GenevaOfficer",
                    this.SafeFloorPos(this.GetGenevaOfficerPos(), -26.65),
                    90.00,
                    n"DeadChannelGenevaOfficer",
                    n""
                );
            }
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_genevaScoutId) && !this.m_hallCombatReady {
                this.m_genevaScoutId = this.m_sys.SpawnDynamicNpc(
                    t"Character.DeadChannel_GenevaScout",
                    this.SafeFloorPos(this.GetGenevaScoutPos(), -26.65),
                    110.00,
                    n"DeadChannelGenevaScout",
                    n""
                );
            }
            if !this.m_hallCombatReady
                && EntityID.IsDefined(this.m_genevaOfficerId) && des.IsSpawned(this.m_genevaOfficerId)
                && EntityID.IsDefined(this.m_genevaScoutId) && des.IsSpawned(this.m_genevaScoutId) {
                this.m_hallCombatReady = true;
            }
            if this.m_hallCombatReady && !this.m_hallEngaged {
                this.m_hallEngaged = true;
                this.m_hallStartedAt = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
                let off: ref<NPCPuppet> = des.GetEntity(this.m_genevaOfficerId) as NPCPuppet;
                let sct: ref<NPCPuppet> = des.GetEntity(this.m_genevaScoutId) as NPCPuppet;
                this.m_sys.MakeNpcHostile(off, player);
                this.m_sys.MakeNpcHostile(sct, player);
            }
            if this.m_hallEngaged {
                let offLive: ref<NPCPuppet> = des.GetEntity(this.m_genevaOfficerId) as NPCPuppet;
                let sctLive: ref<NPCPuppet> = des.GetEntity(this.m_genevaScoutId) as NPCPuppet;
                if IsDefined(offLive) && !offLive.IsDead() && !NPCPuppet.IsInCombat(offLive) {
                    this.m_sys.MakeNpcHostile(offLive, player);
                }
                if IsDefined(sctLive) && !sctLive.IsDead() && !NPCPuppet.IsInCombat(sctLive) {
                    this.m_sys.MakeNpcHostile(sctLive, player);
                }
                if !this.m_hallBarkPlayed && !this.m_sys.m_isPlayingDialogueSequence {
                    this.m_hallBarkPlayed = true;
                    let steps: array<ref<DeadChannelSpeechStep>>;
                    ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_geneva_hall_bark", n"geneva", n"Guardia Ginebra", scnDialogLineType.Regular, 5.80));
                    this.m_sys.StartSpeechSequence(steps, 0);
                }
            }
        }
    }

    private final func TriggerVaultPurgeCombat(player: ref<PlayerPuppet>) -> Void {
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !IsDefined(player) {
            return;
        }
        if !this.m_vaultPurgeEngaged && EntityID.IsDefined(this.m_purge1Id) && des.IsSpawned(this.m_purge1Id)
            && EntityID.IsDefined(this.m_purge2Id) && des.IsSpawned(this.m_purge2Id) {
            this.m_vaultPurgeEngaged = true;
            this.m_vaultPurgeStartedAt = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
            let p1: ref<NPCPuppet> = des.GetEntity(this.m_purge1Id) as NPCPuppet;
            let p2: ref<NPCPuppet> = des.GetEntity(this.m_purge2Id) as NPCPuppet;
            this.m_sys.MakeNpcHostile(p1, player);
            this.m_sys.MakeNpcHostile(p2, player);
            this.m_sableVaultCombatActive = true;
            this.m_sys.EngageNpcAsCombatAlly(this.m_sableVaultId, player, this.m_purge1Id, this.m_purge2Id, new EntityID());
        }
    }

    public final func EnsureVaultPropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        this.m_sys.SetMikoshiVaultVariantActive(true);
        let floorReady: Bool = this.m_sys.HasStaticFloorNear(this.GetVaultSpawnPos(), -26.65, 1.50, 1.50);
        if !floorReady && this.m_vaultStreamWaitTicks < 12 {
            this.m_vaultStreamWaitTicks += 1;
            return;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if qs.GetFact(n"dc_a2_hex_rom_taken") == 0 && !this.m_sys.IsStaticPropAliveOrSpawning(this.m_hexPedestalId) {
                ses.DespawnTagged(n"DeadChannelHexPedestal");
                this.m_hexPedestalId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_hex_rom_pedestal.ent",
                    this.SafeVaultFloorPos(this.GetHexPedestalPos(), -26.85),
                    90.00,
                    n"DeadChannelHexPedestal"
                );
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_vaultDeckId) {
                ses.DespawnTagged(n"DeadChannelVaultDeck");
                this.m_vaultDeckId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_sensora_vault_deck.ent",
                    this.SafeVaultFloorPos(this.GetVaultDeckPos(), -26.85),
                    20.00,
                    n"DeadChannelVaultDeck"
                );
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_extractId) {
                ses.DespawnTagged(n"DeadChannelSensoraExtract");
                this.m_extractId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_return_anchor_terminal.ent",
                    this.SafeVaultFloorPos(this.GetExtractPos(), -26.85),
                    -165.00,
                    n"DeadChannelSensoraExtract"
                );
            }
        }

        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
        let sPos: Vector4 = this.SafeVaultFloorPos(this.GetSableVaultPos(), -26.85);
        if IsDefined(des) && EntityID.IsDefined(this.m_sableVaultId) && des.IsSpawned(this.m_sableVaultId) {
            let existingSableV: ref<NPCPuppet> = des.GetEntity(this.m_sableVaultId) as NPCPuppet;
            if IsDefined(existingSableV) && NotEquals(existingSableV.GetRecordID(), t"Character.DeadChannel_SableCombat") {
                this.m_sys.StopNpcWorkspotById(this.m_sableVaultId);
                des.DeleteTagged(n"DeadChannelSableSensoraVault");
                this.m_sableVaultId = new EntityID();
            }
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_sableVaultId) {
            this.m_sableVaultId = this.m_sys.SpawnDynamicNpc(
                t"Character.DeadChannel_SableCombat",
                new Vector4(sPos.X, sPos.Y, sPos.Z + 0.05, 1.00),
                this.GetSableVaultYaw(),
                n"DeadChannelSableSensoraVault",
                n"default"
            );
        }

        let vaultCombatPendingOrActive: Bool = stage <= 7;
        let sableInVaultCombat: Bool = stage == 7 && (this.m_vaultPurgeReady || this.m_vaultPurgeEngaged);
        let sableSpawned: Bool = IsDefined(des) && EntityID.IsDefined(this.m_sableVaultId) && des.IsSpawned(this.m_sableVaultId);
        if vaultCombatPendingOrActive {
            if IsDefined(des) && (this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableVaultWsId) || EntityID.IsDefined(des.GetTaggedID(n"DC_WS_A2_SableVault"))) {
                this.m_sys.StopNpcWorkspotById(this.m_sableVaultId);
                des.DeleteTagged(n"DC_WS_A2_SableVault");
                this.m_sableVaultWsId = new EntityID();
            }
            if sableInVaultCombat {
                this.m_sableVaultCombatActive = true;
                this.m_sys.EngageNpcAsCombatAlly(this.m_sableVaultId, player, this.m_purge1Id, this.m_purge2Id, new EntityID());
            } else {
                if this.m_sableVaultCombatActive {
                    this.m_sys.DisengageNpcFromCombatAlly(this.m_sableVaultId, player);
                    this.m_sableVaultCombatActive = false;
                    this.m_sableVaultDisengagedAt = nowSim;
                }
                if sableSpawned {
                    this.m_sys.StopNpcWorkspotById(this.m_sableVaultId);
                    this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_sableVaultId) as NPCPuppet, player);
                }
            }
        } else {
            if this.m_sableVaultCombatActive {
                this.m_sys.DisengageNpcFromCombatAlly(this.m_sableVaultId, player);
                this.m_sableVaultCombatActive = false;
                this.m_sableVaultDisengagedAt = nowSim;
            }
            if sableSpawned {
                this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_sableVaultId) as NPCPuppet, player);
            }
            if this.m_sableVaultDisengagedAt <= 0.00 || (nowSim - this.m_sableVaultDisengagedAt) >= 1.80 {
                if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableVaultWsId) {
                    this.m_sableVaultWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_sable_clinic.ent", sPos, this.GetSableVaultYaw(), n"DC_WS_A2_SableVault");
                }
                this.m_sys.EnsureNpcInWorkspot(this.m_sableVaultId, this.m_sableVaultWsId, n"sable_clinic");
                this.m_sys.RefreshAmbientNpcPresence(this.m_sableVaultId, n"sable", player);
            }
        }

        if stage == 7 && IsDefined(des) && des.IsReady() {
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_purge1Id) && !this.m_vaultPurgeReady {
                this.m_purge1Id = this.m_sys.SpawnDynamicNpc(
                    t"Character.DeadChannel_GenevaPurge1",
                    this.SafeVaultFloorPos(this.GetPurge1Pos(), -26.85),
                    175.00,
                    n"DeadChannelGenevaPurge1",
                    n""
                );
            }
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_purge2Id) && !this.m_vaultPurgeReady {
                this.m_purge2Id = this.m_sys.SpawnDynamicNpc(
                    t"Character.DeadChannel_GenevaPurge2",
                    this.SafeVaultFloorPos(this.GetPurge2Pos(), -26.85),
                    160.00,
                    n"DeadChannelGenevaPurge2",
                    n""
                );
            }
            if !this.m_vaultPurgeReady
                && EntityID.IsDefined(this.m_purge1Id) && des.IsSpawned(this.m_purge1Id)
                && EntityID.IsDefined(this.m_purge2Id) && des.IsSpawned(this.m_purge2Id) {
                this.m_vaultPurgeReady = true;
            }
            if this.m_vaultPurgeReady && !this.m_vaultPurgeEngaged {
                this.TriggerVaultPurgeCombat(player);
            }
            if this.m_vaultPurgeEngaged {
                let p1Live: ref<NPCPuppet> = des.GetEntity(this.m_purge1Id) as NPCPuppet;
                let p2Live: ref<NPCPuppet> = des.GetEntity(this.m_purge2Id) as NPCPuppet;
                if IsDefined(p1Live) && !p1Live.IsDead() && !NPCPuppet.IsInCombat(p1Live) {
                    this.m_sys.MakeNpcHostile(p1Live, player);
                }
                if IsDefined(p2Live) && !p2Live.IsDead() && !NPCPuppet.IsInCombat(p2Live) {
                    this.m_sys.MakeNpcHostile(p2Live, player);
                }
            }
        }

        if !this.m_vaultDiagLogged && IsDefined(player) {
            this.m_vaultDiagLogged = true;
            let ppV: Vector4 = player.GetWorldPosition();
            let pedLog: Vector4 = this.SafeVaultFloorPos(this.GetHexPedestalPos(), -26.85);
            let deckLog: Vector4 = this.SafeVaultFloorPos(this.GetVaultDeckPos(), -26.85);
            let exLog: Vector4 = this.SafeVaultFloorPos(this.GetExtractPos(), -26.85);
            FTLog("[DeadChannel][Act2] Vault loc9 floorReady=" + ToString(floorReady)
                + " pZ=" + FloatToStringPrec(ppV.Z, 2)
                + " pedZ=" + FloatToStringPrec(pedLog.Z, 2)
                + " deckZ=" + FloatToStringPrec(deckLog.Z, 2)
                + " sZ=" + FloatToStringPrec(sPos.Z, 2)
                + " exZ=" + FloatToStringPrec(exLog.Z, 2));
        }
    }

    // --- Sincronización de Monitor SimStim y Marcadores ---

    public final func SyncSimStimHudFromState(player: ref<PlayerPuppet>, loc: Int32, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        if loc < 7 {
            if !this.m_isViewingCamera {
                this.m_sys.HideSimStimHud();
            }
            return;
        }
        let simOn: Bool = IsDefined(qs) && qs.GetFact(n"dc_a2_simstim_active") > 0;
        if !simOn && !this.m_isViewingCamera {
            this.m_sys.HideSimStimHud();
            return;
        }
        if this.m_isViewingCamera {
            let camBadge: String = Equals(this.m_activeCamId, this.m_cam01Id)
                ? this.m_sys.GetLoc(n"dc_sim_a2_cam01_badge", "[CAM-01 HALL]")
                : this.m_sys.GetLoc(n"dc_sim_a2_cam02_badge", "[CAM-02 TORRETA]");
            this.m_sys.SetSimStimHudState(
                true,
                n"cam",
                "COAX CCTV // SENSORA",
                camBadge,
                this.m_sys.GetLoc(n"dc_simstim_cam", "Circuito cerrado CCTV cableado activo"),
                this.m_sys.GetLoc(n"dc_sim_a2_cam_detail", "DPAD IZQ/DER: ALTERNAR CÁMARAS  //  SALIR: [ESC/C]"),
                this.m_sys.GetLoc(n"dc_sim_coax_nowifi", "ENLACE COAXIAL FÍSICO // SIN WI-FI"),
                false
            );
            return;
        }
        if stage == 7 {
            this.m_sys.SetSimStimHudState(
                true,
                n"sable",
                "SIMSTIM // SABLE-04",
                this.m_sys.GetLoc(n"dc_sim_a2_purge_badge", "[ALERTA PURGA]"),
                this.m_sys.GetLoc(n"dc_sim_a2_purge_status", "¡ESCUADRÓN DE PURGA EN LA BÓVEDA CRIOGÉNICA!"),
                this.m_sys.GetLoc(n"dc_sim_a2_purge_detail", "ELIMINA A LOS EJECUTORES ANTES DE EXTRAER"),
                this.m_sys.GetLoc(n"dc_sim_a2_purge_sig", "PORTADORA CRÍTICA // BRECHA ACTIVA"),
                true
            );
            return;
        }
        if stage >= 6 {
            let romTaken: Bool = IsDefined(qs) && qs.GetFact(n"dc_a2_hex_rom_taken") > 0;
            this.m_sys.SetSimStimHudState(
                true,
                n"sable",
                "SIMSTIM // SABLE-04",
                this.m_sys.GetLoc(n"dc_sim_a2_vault_badge", "[BÓVEDA CRIO]"),
                this.m_sys.GetLoc(n"dc_simstim_vault", "Bóveda Criogénica Sensora — Núcleo Hex"),
                romTaken
                    ? this.m_sys.GetLoc(n"dc_sim_a2_vault_plug", "CONECTA EL CARTUCHO ROM EN LA CUBIERTA SUR")
                    : this.m_sys.GetLoc(n"dc_sim_a2_vault_take", "EXTRAE EL CARTUCHO ROM DEL PEDESTAL CENTRAL"),
                this.m_sys.GetLoc(n"dc_sim_142_copper", "14.2 MHz COAXIAL // MALLA DE COBRE"),
                false
            );
            return;
        }
        if IsDefined(qs) && qs.GetFact(n"dc_a2_turret_down") > 0 {
            this.m_sys.SetSimStimHudState(
                true,
                n"sable",
                "SIMSTIM // SABLE-04",
                this.m_sys.GetLoc(n"dc_sim_a2_turret_badge", "[TORRETA OFF]"),
                this.m_sys.GetLoc(n"dc_simstim_clear", "Torreta desactivada — Esclusa inferior libre"),
                stage >= 5
                    ? this.m_sys.GetLoc(n"dc_sim_a2_hall_fight", "ABATE A LA PATRULLA DE GINEBRA EN LA GALERÍA")
                    : this.m_sys.GetLoc(n"dc_sim_a2_hall_enter", "CRUZA LA ESCLUSA HACIA LA GALERÍA INFERIOR"),
                this.m_sys.GetLoc(n"dc_sim_142_nowifi", "14.2 MHz COAXIAL // SIN WI-FI"),
                false
            );
            return;
        }
        this.m_sys.SetSimStimHudState(
            true,
            n"sable",
            "SIMSTIM // SABLE-04",
            "[COAX 1984]",
            this.m_sys.GetLoc(n"dc_simstim_ready", "Enlace SimStim activo"),
            this.m_sys.GetLoc(n"dc_sim_a2_cam_sweep", "BARRE CAM-01/CAM-02 Y APAGA TORRETA KUANG-0"),
            this.m_sys.GetLoc(n"dc_sim_142_nowifi", "14.2 MHz COAXIAL // SIN WI-FI"),
            false
        );
    }

    private final func ResolveLiveTargetPos(primaryId: EntityID, primaryFallback: Vector4, secondaryId: EntityID, secondaryFallback: Vector4, anchorPos: Vector4, engaged: Bool) -> Vector4 {
        let elapsedCheck: Float = engaged ? 0.50 : 0.00;
        if EntityID.IsDefined(primaryId) && !this.m_sys.IsNpcNeutralized(primaryId, anchorPos, elapsedCheck) {
            return this.GetLiveNpcPosOrFallback(primaryId, primaryFallback, 4.00);
        }
        if EntityID.IsDefined(secondaryId) && !this.m_sys.IsNpcNeutralized(secondaryId, anchorPos, elapsedCheck) {
            return this.GetLiveNpcPosOrFallback(secondaryId, secondaryFallback, 4.00);
        }
        return primaryFallback;
    }

    private final func SyncStageMappin(stage: Int32, loc: Int32, qs: ref<QuestsSystem>) -> Void {
        let qPath: String = "quests/side_quest/dead_channel_act2_quest";
        let pPath: String = "quests/side_quest/dead_channel_act2_quest/phase_act2";
        if stage <= 0 || stage >= 9 {
            this.m_sys.SyncObjectivePinLoop(0, qPath, pPath, "", "", this.AllPinPaths());
            this.m_sys.ClearMappin();
            return;
        }
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage);
        this.m_sys.SyncObjectivePinLoop(200 + stage, qPath, pPath, objPath, pinPath, this.AllPinPaths());

        if stage == 1 || loc == 0 {
            let kabukiPinPos: Vector4 = new Vector4(this.m_kabukiTermPos.X, this.m_kabukiTermPos.Y, this.m_kabukiTermPos.Z + 1.45, 1.00);
            this.m_sys.UpdateDynamicMappin(200 + stage, objPath, stage == 1, kabukiPinPos, n"dc_mappin_a2_kabuki", "Sarcófago 1986-X (Acto II — Pirámide Sensora)");
            return;
        }
        if stage == 2 {
            let sablePos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_sableCtrlId, this.SafeFloorPos(this.GetSableCtrlPos(), -21.65), 1.20);
            this.m_sys.UpdateDynamicMappin(202, objPath, false, new Vector4(sablePos.X, sablePos.Y, sablePos.Z + 1.85, 1.00), n"dc_mappin_a2_sable", "Sable (Sala Técnica)");
            return;
        }
        if stage == 3 {
            let conPos: Vector4 = this.SafeFloorPos(this.GetConsolePos(), -21.65);
            this.m_sys.UpdateDynamicMappin(203, objPath, false, new Vector4(conPos.X, conPos.Y, conPos.Z + 1.60, 1.00), n"dc_mappin_a2_console", "Consola Coaxial (Apagar Torreta Kuang-0)");
            return;
        }
        if stage == 4 {
            let airPos: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
            this.m_sys.UpdateDynamicMappin(204, objPath, false, new Vector4(airPos.X, airPos.Y, airPos.Z + 1.65, 1.00), n"dc_mappin_a2_airlock", "Esclusa de Seguridad (Descender)");
            return;
        }
        if stage == 5 {
            if loc == 7 {
                let airPos5: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
                this.m_sys.UpdateDynamicMappin(205, objPath, false, new Vector4(airPos5.X, airPos5.Y, airPos5.Z + 1.65, 1.00), n"dc_mappin_a2_airlock", "Esclusa de Seguridad (Descender)");
            } else {
                let hallEnemyPos: Vector4 = this.ResolveLiveTargetPos(this.m_genevaOfficerId, this.SafeFloorPos(this.GetGenevaOfficerPos(), -26.65), this.m_genevaScoutId, this.SafeFloorPos(this.GetGenevaScoutPos(), -26.65), this.GetGenevaOfficerPos(), this.m_hallEngaged);
                this.m_sys.UpdateDynamicMappin(205, objPath, false, new Vector4(hallEnemyPos.X, hallEnemyPos.Y, hallEnemyPos.Z + 1.85, 1.00), n"dc_mappin_a2_hall", "Patrulla de División Ginebra");
            }
            return;
        }
        if stage == 6 {
            if loc == 7 {
                let airPos6: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
                this.m_sys.UpdateDynamicMappin(206, objPath, false, new Vector4(airPos6.X, airPos6.Y, airPos6.Z + 1.65, 1.00), n"dc_mappin_a2_airlock", "Esclusa de Seguridad (Descender)");
            } else if loc == 8 {
                let vDoorPos: Vector4 = this.SafeFloorPos(this.GetVaultDoorPos(), -26.65);
                this.m_sys.UpdateDynamicMappin(206, objPath, false, new Vector4(vDoorPos.X, vDoorPos.Y, vDoorPos.Z + 1.65, 1.00), n"dc_mappin_a2_vault_door", "Mamparo Criogénico de Sensora");
            } else if IsDefined(qs) && qs.GetFact(n"dc_a2_hex_rom_taken") == 0 {
                let pedPos: Vector4 = this.SafeVaultFloorPos(this.GetHexPedestalPos(), -26.85);
                this.m_sys.UpdateDynamicMappin(206, objPath, false, new Vector4(pedPos.X, pedPos.Y, pedPos.Z + 1.45, 1.00), n"dc_mappin_a2_pedestal", "Pedestal de Silicio (Cartucho ROM Hex)");
            } else {
                let deckPos: Vector4 = this.SafeVaultFloorPos(this.GetVaultDeckPos(), -26.85);
                this.m_sys.UpdateDynamicMappin(206, objPath, false, new Vector4(deckPos.X, deckPos.Y, deckPos.Z + 1.55, 1.00), n"dc_mappin_a2_vault_deck", "Cubierta Cableada de la Bóveda");
            }
            return;
        }
        if stage == 7 {
            if loc == 7 {
                let airPos7: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
                this.m_sys.UpdateDynamicMappin(207, objPath, false, new Vector4(airPos7.X, airPos7.Y, airPos7.Z + 1.65, 1.00), n"dc_mappin_a2_airlock", "Esclusa de Seguridad (Descender)");
            } else if loc == 8 {
                let vDoorPos7: Vector4 = this.SafeFloorPos(this.GetVaultDoorPos(), -26.65);
                this.m_sys.UpdateDynamicMappin(207, objPath, false, new Vector4(vDoorPos7.X, vDoorPos7.Y, vDoorPos7.Z + 1.65, 1.00), n"dc_mappin_a2_vault_door", "Mamparo Criogénico de Sensora");
            } else {
                let purgePos: Vector4 = this.ResolveLiveTargetPos(this.m_purge1Id, this.SafeVaultFloorPos(this.GetPurge1Pos(), -26.85), this.m_purge2Id, this.SafeVaultFloorPos(this.GetPurge2Pos(), -26.85), this.GetPurge1Pos(), this.m_vaultPurgeEngaged);
                this.m_sys.UpdateDynamicMappin(207, objPath, false, new Vector4(purgePos.X, purgePos.Y, purgePos.Z + 1.85, 1.00), n"dc_mappin_a2_purge", "Escuadrón de Purga de Ginebra");
            }
            return;
        }
        if stage == 8 {
            if loc == 7 {
                let airPos8: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
                this.m_sys.UpdateDynamicMappin(208, objPath, false, new Vector4(airPos8.X, airPos8.Y, airPos8.Z + 1.65, 1.00), n"dc_mappin_a2_airlock", "Esclusa de Seguridad (Descender)");
            } else if loc == 8 {
                let vDoorPos8: Vector4 = this.SafeFloorPos(this.GetVaultDoorPos(), -26.65);
                this.m_sys.UpdateDynamicMappin(208, objPath, false, new Vector4(vDoorPos8.X, vDoorPos8.Y, vDoorPos8.Z + 1.65, 1.00), n"dc_mappin_a2_vault_door", "Mamparo Criogénico de Sensora");
            } else {
                let exPos: Vector4 = this.SafeVaultFloorPos(this.GetExtractPos(), -26.85);
                this.m_sys.UpdateDynamicMappin(208, objPath, false, new Vector4(exPos.X, exPos.Y, exPos.Z + 1.60, 1.00), n"dc_mappin_a2_extract", "Conducto de Extracción (Volver a Kabuki)");
            }
            return;
        }
        this.m_sys.ClearMappin();
    }

    // --- Bucle Principal de Acto II ---

    public final func Tick(player: ref<PlayerPuppet>, phoneOpen: Bool, fullGameplay: Bool) -> Float {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        if !IsDefined(qs) {
            return 0.70;
        }

        let stage: Int32 = qs.GetFact(n"dc_act02_stage");
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let pPos: Vector4 = player.GetWorldPosition();

        if loc == 0 && this.m_sys.IsDialogActiveForOwner(n"dc_kabuki_terminal") && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) > 36.00 {
            this.m_sys.HideDialogChoices();
        }

        if qs.GetFact(n"dc_act02_done") > 0 {
            this.m_sys.HideSimStimHud();
            this.SyncStageMappin(9, loc, qs);
            if loc == 0 {
                this.EnsureKabukiBridgeSpawned(player);
                if !phoneOpen && !this.m_sys.IsUiBlockingWorldInput() && !this.m_sys.IsDialogActive() && !this.m_sys.IsSpeechBlockingWorldInteraction()
                    && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                    this.m_sys.ShowWorldInteraction(200, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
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
            qs.SetFact(n"dc_act02_stage", 1);
            this.ActivateObjectiveStage(1, true);
            this.m_sys.ShowRelicBanner(n"dc_banner_a2_ready", "[CANAL MUERTO — ACTO II] Pista 2 (La Pirámide Sensora) disponible en 1986-X");
            return 0.45;
        }

        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v053_a2_migrated") == 0 {
            qs.SetFact(n"dc_v053_a2_migrated", 1);
            if loc >= 7 {
                this.CleanupEntities();
                if loc == 7 && (pPos.Z > -20.80 || pPos.Z < -22.80) {
                    this.m_sys.PrewarmAndTeleport(this.GetCtrlSpawnPos(), this.GetCtrlSpawnYaw(), 7, 0);
                }
                this.m_sys.ForceRefreshQuestPin();
                return 0.25;
            }
        }

        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v054_a2_migrated") == 0 {
            if loc == 9 {
                this.m_sys.SetMikoshiVaultVariantActive(true);
                let migFloorReady: Bool = this.m_sys.HasStaticFloorNear(this.GetVaultSpawnPos(), -26.65, 1.50, 1.50);
                if migFloorReady || this.m_vaultStreamWaitTicks >= 10 {
                    qs.SetFact(n"dc_v054_a2_migrated", 1);
                    this.CleanupEntities();
                    this.m_sys.PrewarmAndTeleport(this.GetVaultSpawnPos(), this.GetVaultSpawnYaw(), 9, 0);
                    this.m_sys.ForceRefreshQuestPin();
                    return 0.25;
                }
                this.m_vaultStreamWaitTicks += 1;
                return 0.20;
            }
            qs.SetFact(n"dc_v054_a2_migrated", 1);
            if loc >= 7 {
                this.CleanupEntities();
                this.m_sys.ForceRefreshQuestPin();
                return 0.25;
            }
        }

        if loc >= 7 {
            this.m_sys.SetMikoshiVaultVariantActive(true);
        }

        if loc == 8 && this.m_pendingVaultEntry {
            let nowEntry: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            if this.m_sys.HasStaticFloorNear(this.GetVaultSpawnPos(), -26.65, 1.50, 1.50) || (nowEntry - this.m_pendingVaultEntryAt) >= 2.50 {
                this.m_pendingVaultEntry = false;
                this.m_sys.PrewarmAndTeleport(this.GetVaultSpawnPos(), this.GetVaultSpawnYaw(), 9, 303);
                return 0.25;
            }
            return 0.15;
        }

        if loc == 0 {
            this.EnsureKabukiBridgeSpawned(player);
            this.m_sys.HideSimStimHud();
        } else if loc == 7 {
            this.EnsureControlRoomPropsAndActors(player, stage, qs);
        } else if loc == 8 {
            this.EnsureHallPropsAndActors(player, stage, qs);
        } else if loc == 9 {
            this.EnsureVaultPropsAndActors(player, stage, qs);
        }

        this.SyncSimStimHudFromState(player, loc, stage, qs);
        this.SyncStageMappin(stage, loc, qs);

        // Combate Galería (loc == 8, stage == 5)
        if loc == 8 && stage == 5 && this.m_hallCombatReady {
            let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            let elapsedHall: Float = this.m_hallStartedAt > 0.00 ? (nowSim - this.m_hallStartedAt) : 0.00;
            if this.m_sys.IsNpcNeutralized(this.m_genevaOfficerId, this.GetGenevaOfficerPos(), elapsedHall)
                && this.m_sys.IsNpcNeutralized(this.m_genevaScoutId, this.GetGenevaScoutPos(), elapsedHall) {
                this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/05_a2_security_patrol", 6);
                this.m_sys.ShowRelicBanner(n"dc_banner_a2_vault_open", "[GALERÍA DESPEJADA] Mamparo criogénico abierto — Entra en la Bóveda Sensora");
                let steps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a2_sable_vault_ready", n"sable", n"Sable", scnDialogLineType.Holocall, 10.26));
                this.m_sys.StartSpeechSequence(steps, 0);
                return 0.30;
            }
        }

        // Combate Purga en Bóveda (loc == 9, stage == 7)
        if loc == 9 && stage == 7 && this.m_vaultPurgeReady {
            let nowSimP: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            let elapsedPurge: Float = this.m_vaultPurgeStartedAt > 0.00 ? (nowSimP - this.m_vaultPurgeStartedAt) : 0.00;
            if this.m_sys.IsNpcNeutralized(this.m_purge1Id, this.GetPurge1Pos(), elapsedPurge)
                && this.m_sys.IsNpcNeutralized(this.m_purge2Id, this.GetPurge2Pos(), elapsedPurge) {
                this.m_sys.DisengageNpcFromCombatAlly(this.m_sableVaultId, player);
                this.m_sableVaultCombatActive = false;
                this.m_sableVaultDisengagedAt = nowSimP;
                this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act2_quest/phase_act2/07_a2_purge_squad", 8);
                this.SyncSimStimHudFromState(player, 9, 8, qs);
                let stepsP: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsP, this.m_sys.MakeSpeechStep(n"dc_a2_sable_escape_ok", n"sable", n"Sable", scnDialogLineType.Regular, 9.08));
                this.m_sys.StartSpeechSequence(stepsP, 0);
                return 0.30;
            }
        }

        if phoneOpen || this.m_sys.IsUiBlockingWorldInput() || this.m_sys.IsDialogActive() || this.m_sys.IsSpeechBlockingWorldInteraction() || this.m_sys.IsNativeInteractionHubBlocking() {
            this.m_sys.HideWorldInteraction();
            return 0.25;
        }

        if loc == 0 {
            if this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(200, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                return 0.14;
            }
        } else if loc == 7 {
            let sableIntPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_sableCtrlId, this.SafeFloorPos(this.GetSableCtrlPos(), -21.65), 1.20);
            if stage == 2 && this.m_sys.ComputeDistanceSq(pPos, sableIntPos) <= 7.84 && AbsF(pPos.Z - sableIntPos.Z) <= 2.20 {
                this.m_sys.ShowWorldInteraction(201, n"dc_hub_a2_sable_title", "Sable", n"dc_act_a2_sable_talk", "Hablar con Sable", true);
                return 0.14;
            }
            let conIntPos: Vector4 = this.SafeFloorPos(this.GetConsolePos(), -21.65);
            if this.m_sys.ComputeDistanceSq(pPos, conIntPos) <= 6.25 && AbsF(pPos.Z - conIntPos.Z) <= 2.20 {
                this.m_sys.ShowWorldInteraction(202, n"dc_hub_a2_console_title", "Consola Coaxial de Sensora", n"dc_act_a2_console_use", "Conectar conmutador SimStim / CCTV", false);
                return 0.14;
            }
            let airIntPos: Vector4 = this.SafeFloorPos(this.GetAirlockDownPos(), -21.65);
            if this.m_sys.ComputeDistanceSq(pPos, airIntPos) <= 4.00 && AbsF(pPos.Z - airIntPos.Z) <= 2.20 {
                if stage < 4 && qs.GetFact(n"dc_a2_turret_down") == 0 {
                    this.m_sys.ShowWorldInteraction(203, n"dc_hub_a2_airlock_locked", "Esclusa de Seguridad [BLOQUEADA]", n"dc_act_a2_airlock_locked", "Apaga primero la torreta en la Consola Coaxial (pared norte)", false);
                } else {
                    this.m_sys.ShowWorldInteraction(203, n"dc_hub_a2_airlock_title", "Esclusa de Seguridad", n"dc_act_a2_airlock_down", "Descender a Galería de Seguridad", false);
                }
                return 0.14;
            }
        } else if loc == 8 {
            if this.m_sys.ComputeDistanceSq(pPos, this.SafeFloorPos(this.GetVaultDoorPos(), -26.65)) <= 7.84 && AbsF(pPos.Z + 26.65) <= 2.60 {
                if stage < 6 {
                    this.m_sys.ShowWorldInteraction(205, n"dc_hub_a2_vault_locked", "Mamparo Criogénico [SELLADO]", n"dc_act_a2_vault_locked", "Neutraliza a la patrulla de Ginebra para abrir", false);
                } else {
                    this.m_sys.ShowWorldInteraction(205, n"dc_hub_a2_vault_door_title", "Mamparo Criogénico de Sensora", n"dc_act_a2_vault_door_open", "Entrar en Bóveda Criogénica", false);
                }
                return 0.14;
            }
            if this.m_sys.ComputeDistanceSq(pPos, this.SafeFloorPos(this.GetAirlockUpPos(), -26.65)) <= 6.25 && AbsF(pPos.Z + 26.65) <= 2.60 {
                this.m_sys.ShowWorldInteraction(204, n"dc_hub_a2_airlock_title", "Esclusa Superior", n"dc_act_a2_airlock_up", "Subir a Sala Técnica", false);
                return 0.14;
            }
        } else if loc == 9 {
            let pedIntPos: Vector4 = this.SafeVaultFloorPos(this.GetHexPedestalPos(), -26.85);
            if qs.GetFact(n"dc_a2_hex_rom_taken") == 0
                && this.m_sys.ComputeDistanceSq(pPos, pedIntPos) <= 4.84 && AbsF(pPos.Z - pedIntPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(206, n"dc_hub_a2_pedestal_title", "Pedestal Criogénico ROM", n"dc_act_a2_pedestal_take", "Recoger Cartucho ROM de Hex", false);
                return 0.14;
            }
            let deckIntPos: Vector4 = this.SafeVaultFloorPos(this.GetVaultDeckPos(), -26.85);
            if stage == 6
                && this.m_sys.ComputeDistanceSq(pPos, deckIntPos) <= 4.84 && AbsF(pPos.Z - deckIntPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(207, n"dc_hub_a2_vault_deck_title", "Cubierta Cableada de la Bóveda", n"dc_act_a2_vault_deck_use", "Enchufar cartucho ROM de Hex por cable", false);
                return 0.14;
            }
            let exIntPos: Vector4 = this.SafeVaultFloorPos(this.GetExtractPos(), -26.85);
            if stage >= 7
                && this.m_sys.ComputeDistanceSq(pPos, exIntPos) <= 5.76 && AbsF(pPos.Z - exIntPos.Z) <= 2.60 {
                if stage < 8 {
                    this.m_sys.ShowWorldInteraction(208, n"dc_hub_a2_extract_locked", "Conducto de Extracción [BLOQUEADO]", n"dc_act_a2_extract_locked", "Abate al escuadrón de purga para escapar", false);
                } else {
                    this.m_sys.ShowWorldInteraction(208, n"dc_hub_a2_extract_title", "Conducto de Extracción 1986-X", n"dc_act_a2_extract_kabuki", "Desconectarse y volver a Kabuki", false);
                }
                return 0.14;
            }
        }

        this.m_sys.HideWorldInteraction();
        return 0.22;
    }
}
