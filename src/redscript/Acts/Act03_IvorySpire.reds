// ============================================================================
// Dead Channel (Canal Muerto) — Acto III: «La Aguja Solsticio y Villa Marfil»
// Base Game 2.x (0 ep1): Aguja Orbital (#loc_q201_space_station, Z=1310.43)
// + Villa Marfil (Ático Panorámico Westbrook loc_sq026_hiromis_apartment, Z=323.25 / 322.25), Tercera Elena, Duelo Kuro y Giro #2
// ============================================================================

module DeadChannel

public class DeadChannelAct03Handler extends IScriptable {
    private let m_sys: wref<DeadChannelSystem>;

    // Entidades de Kabuki, Aguja Orbital Solsticio (loc 10) y Villa Marfil (loc 11)
    private let m_kabukiTermId: EntityID;
    private let m_kabukiTermPos: Vector4;

    private let m_sableOrbitalId: EntityID;
    private let m_sableOrbitalWsId: EntityID;
    private let m_mercerOrbitalId: EntityID;
    private let m_mercerOrbitalWsId: EntityID;
    private let m_orbitalConsoleId: EntityID;
    private let m_orbitalLogoCoverId: EntityID;
    private let m_orbitalCoverLogged: Bool;

    private let m_sableVillaId: EntityID;
    private let m_sableVillaWsId: EntityID;
    private let m_elenaId: EntityID;
    private let m_elenaWsId: EntityID;
    private let m_kuroId: EntityID;
    private let m_villaGuardId: EntityID;
    private let m_villaSealConsoleId: EntityID;

    private let m_pendingOrbitalEntry: Bool;
    private let m_pendingOrbitalEntryAt: Float;
    private let m_pendingOrbitalStageTarget: Int32;
    private let m_orbitalStreamWaitTicks: Int32;
    private let m_villaStreamWaitTicks: Int32;
    private let m_orbitalDiagLogged: Bool;
    private let m_villaDiagLogged: Bool;

    private let m_kuroDuelReady: Bool;
    private let m_kuroDuelEngaged: Bool;
    private let m_kuroDuelStartedAt: Float;
    private let m_kuroBarkPlayed: Bool;
    private let m_sableVillaCombatActive: Bool;
    private let m_sableVillaDisengagedAt: Float;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.m_kabukiTermId = new EntityID();
        this.m_kabukiTermPos = new Vector4(-1148.55, 1659.40, 22.80, 1.00);
        this.ResetRuntimeFlags();
    }

    private final func ResetRuntimeFlags() -> Void {
        this.m_sableOrbitalId = new EntityID();
        this.m_sableOrbitalWsId = new EntityID();
        this.m_mercerOrbitalId = new EntityID();
        this.m_mercerOrbitalWsId = new EntityID();
        this.m_orbitalConsoleId = new EntityID();
        this.m_orbitalLogoCoverId = new EntityID();
        this.m_orbitalCoverLogged = false;

        this.m_sableVillaId = new EntityID();
        this.m_sableVillaWsId = new EntityID();
        this.m_elenaId = new EntityID();
        this.m_elenaWsId = new EntityID();
        this.m_kuroId = new EntityID();
        this.m_villaGuardId = new EntityID();
        this.m_villaSealConsoleId = new EntityID();

        this.m_pendingOrbitalEntry = false;
        this.m_pendingOrbitalEntryAt = 0.00;
        this.m_pendingOrbitalStageTarget = 0;
        this.m_orbitalStreamWaitTicks = 0;
        this.m_villaStreamWaitTicks = 0;
        this.m_orbitalDiagLogged = false;
        this.m_villaDiagLogged = false;

        this.m_kuroDuelReady = false;
        this.m_kuroDuelEngaged = false;
        this.m_kuroDuelStartedAt = 0.00;
        this.m_kuroBarkPlayed = false;
        this.m_sableVillaCombatActive = false;
        this.m_sableVillaDisengagedAt = 0.00;
    }

    public final func IsOrbitalPrewarmActive() -> Bool = this.m_pendingOrbitalEntry;

    public final func GetKabukiBridgeBasePos() -> Vector4 = new Vector4(-1148.55, 1659.40, 22.80, 1.00);

    // Subzona 3A: Aguja Orbital Solsticio (loc == 10, #loc_q201_space_station, suelo plano Z = 1310.43)
    public final func GetOrbitalSpawnPos() -> Vector4 = new Vector4(4759.20, -1100.40, 1310.43, 1.00);
    public final func GetOrbitalSpawnYaw() -> Float = -90.00;
    public final func GetSableOrbitalPos() -> Vector4 = new Vector4(4764.60, -1098.80, 1310.43, 1.00);
    public final func GetSableOrbitalYaw() -> Float = -140.00;
    public final func GetMercerOrbitalPos() -> Vector4 = new Vector4(4766.20, -1102.20, 1310.43, 1.00);
    public final func GetMercerOrbitalYaw() -> Float = 45.00;
    public final func GetOrbitalConsolePos() -> Vector4 = new Vector4(4770.80, -1098.40, 1310.43, 1.00);
    public final func GetOrbitalConsoleYaw() -> Float = 180.00;
    public final func GetOrbitalHatchPos() -> Vector4 = new Vector4(4776.20, -1100.17, 1310.43, 1.00);

    // Subzona 3B: Villa Marfil (loc == 11, Ático Panorámico Westbrook, galería Z = 323.25 / salón hundido Z = 322.25)
    public final func GetVillaSpawnPos() -> Vector4 = new Vector4(-699.09, 822.77, 323.25, 1.00);
    public final func GetVillaSpawnYaw() -> Float = -18.00;
    public final func GetSableVillaPos() -> Vector4 = new Vector4(-698.66, 821.26, 323.25, 1.00);
    public final func GetSableVillaYaw() -> Float = -15.00;
    public final func GetKuroPos() -> Vector4 = new Vector4(-697.05, 827.18, 323.25, 1.00);
    public final func GetKuroYaw() -> Float = 155.00;
    public final func GetVillaGuardPos() -> Vector4 = new Vector4(-700.75, 829.21, 322.25, 1.00);
    public final func GetVillaGuardYaw() -> Float = -165.00;
    public final func GetElenaPos() -> Vector4 = new Vector4(-696.70, 835.89, 322.25, 1.00);
    public final func GetElenaYaw() -> Float = 170.00;
    public final func GetVillaSealConsolePos() -> Vector4 = new Vector4(-695.74, 837.66, 322.25, 1.00);
    public final func GetVillaSealConsoleYaw() -> Float = 160.00;
    public final func GetVillaExtractPos() -> Vector4 = new Vector4(-703.98, 820.89, 323.25, 1.00);

    private final func SafeOrbitalFloorPos(pos: Vector4) -> Vector4 {
        let safeZ: Float = this.m_sys.FindFloorZInRange(pos, 1310.43, 1.50, 1.80);
        return new Vector4(pos.X, pos.Y, safeZ, 1.00);
    }

    private final func SafeVillaFloorPos(pos: Vector4) -> Vector4 {
        let safeZ: Float = this.m_sys.FindFloorZInRange(pos, pos.Z, 1.20, 1.60);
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
            "quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice/mp_a3_kabuki"
        ];
    }

    public final func CleanupEntities() -> Void {
        if IsDefined(this.m_sys) {
            this.m_sys.StopNpcWorkspotById(this.m_sableOrbitalId);
            this.m_sys.StopNpcWorkspotById(this.m_mercerOrbitalId);
            this.m_sys.StopNpcWorkspotById(this.m_sableVillaId);
            this.m_sys.StopNpcWorkspotById(this.m_elenaId);
            this.m_sys.HideSimStimHud();
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelKabukiBridge");
            ses.DespawnTagged(n"DeadChannelOrbitalConsole");
            ses.DespawnTagged(n"DeadChannelOrbitalLogoCover");
            ses.DespawnTagged(n"DeadChannelVillaSealConsole");
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            des.DeleteTagged(n"DeadChannelSableOrbital");
            des.DeleteTagged(n"DeadChannelMercerOrbital");
            des.DeleteTagged(n"DeadChannelSableVilla");
            des.DeleteTagged(n"DeadChannelElena");
            des.DeleteTagged(n"DeadChannelKuro");
            des.DeleteTagged(n"DeadChannelVillaGuard");
            des.DeleteTagged(n"DC_WS_A3_SableOrbital");
            des.DeleteTagged(n"DC_WS_A3_MercerOrbital");
            des.DeleteTagged(n"DC_WS_A3_SableVilla");
            des.DeleteTagged(n"DC_WS_A3_ElenaVilla");
        }
        if IsDefined(this.m_sys) {
            this.m_sys.EnsureNpcImmortal(this.m_sableVillaId, false, n"DeadChannelSableAlly");
            this.m_sys.EnsureNpcImmortal(this.m_elenaId, false, n"DeadChannelStorySafe");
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
                "quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice/desc_a3_01",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/02_a3_orbital_mercer/desc_a3_02",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/03_a3_orbital_rom_console/desc_a3_03",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/04_a3_cross_orbital_hatch/desc_a3_04",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/05_a3_confront_elena/desc_a3_05",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/06_a3_defeat_kuro/desc_a3_06",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/07_a3_ivory_seal_console/desc_a3_07",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/08_a3_extract_kabuki/desc_a3_08",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/desc_a3_done"
            ];
            for dp in descPaths {
                jm.ChangeEntryState(dp, "gameJournalQuestDescription", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            let objPaths: array<String> = [
                "quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/02_a3_orbital_mercer",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/03_a3_orbital_rom_console",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/04_a3_cross_orbital_hatch",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/05_a3_confront_elena",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/06_a3_defeat_kuro",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/07_a3_ivory_seal_console",
                "quests/side_quest/dead_channel_act3_quest/phase_act3/08_a3_extract_kabuki"
            ];
            for op in objPaths {
                jm.ChangeEntryState(op, "gameJournalQuestObjective", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            jm.ChangeEntryState("quests/side_quest/dead_channel_act3_quest/phase_act3", "gameJournalQuestPhase", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("quests/side_quest/dead_channel_act3_quest", "gameJournalQuest", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
        }

        if IsDefined(qs) {
            qs.SetFact(n"dc_act03_stage", 0);
            qs.SetFact(n"dc_act03_done", 0);
            qs.SetFact(n"dc_a3_mercer_greeted", 0);
            qs.SetFact(n"dc_a3_asked_fracture", 0);
            qs.SetFact(n"dc_a3_asked_elena", 0);
            qs.SetFact(n"dc_a3_orbital_rom_done", 0);
            qs.SetFact(n"dc_a3_hatch_open", 0);
            qs.SetFact(n"dc_a3_elena_greeted", 0);
            qs.SetFact(n"dc_a3_asked_split", 0);
            qs.SetFact(n"dc_a3_asked_mercer_v", 0);
            qs.SetFact(n"dc_a3_kuro_down", 0);
            qs.SetFact(n"dc_a3_twist2_known", 0);
            qs.SetFact(n"dc_a3_narr_orbit", 0);
            qs.SetFact(n"dc_a3_narr_villa", 0);
            qs.SetFact(n"dc_a3_narr_outro", 0);
            qs.SetFact(n"dc_v061_villa_migrated", 0);
        }
    }

    private final func ResolveStageObjAndDesc(stage: Int32, out objPath: String, out descPath: String) -> Void {
        switch stage {
            case 1:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice/desc_a3_01";
                break;
            case 2:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/02_a3_orbital_mercer";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/02_a3_orbital_mercer/desc_a3_02";
                break;
            case 3:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/03_a3_orbital_rom_console";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/03_a3_orbital_rom_console/desc_a3_03";
                break;
            case 4:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/04_a3_cross_orbital_hatch";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/04_a3_cross_orbital_hatch/desc_a3_04";
                break;
            case 5:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/05_a3_confront_elena";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/05_a3_confront_elena/desc_a3_05";
                break;
            case 6:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/06_a3_defeat_kuro";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/06_a3_defeat_kuro/desc_a3_06";
                break;
            case 7:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/07_a3_ivory_seal_console";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/07_a3_ivory_seal_console/desc_a3_07";
                break;
            case 8:
                objPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/08_a3_extract_kabuki";
                descPath = "quests/side_quest/dead_channel_act3_quest/phase_act3/08_a3_extract_kabuki/desc_a3_08";
                break;
            default:
                objPath = "";
                descPath = "";
                break;
        }
    }

    private final func ResolveStagePinPath(stage: Int32) -> String {
        if stage == 1 {
            return "quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice/mp_a3_kabuki";
        }
        return "";
    }

    public final func ActivateObjectiveStage(stage: Int32, notify: Bool) -> Void {
        if !IsDefined(this.m_sys) || stage < 1 || stage > 8 {
            return;
        }
        let questPath: String = "quests/side_quest/dead_channel_act3_quest";
        let phasePath: String = "quests/side_quest/dead_channel_act3_quest/phase_act3";
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage);
        this.m_sys.ActivateObjectiveWithPin(300 + stage, questPath, phasePath, objPath, pinPath, descPath, this.AllPinPaths(), notify);
    }

    private final func AdvanceStage(qs: ref<QuestsSystem>, jm: ref<JournalManager>, prevObj: String, nextStage: Int32) -> Void {
        if IsDefined(qs) && qs.GetFact(n"dc_act03_stage") < nextStage {
            qs.SetFact(n"dc_act03_stage", nextStage);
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

    // --- Hubs de Diálogo Nativos del Acto III ---

    public final func ShowMercerOrbitalDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a3_asked_fracture") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_mercer_fracture", "Estás perdiendo el hilo, Mercer. ¿Qué te borró Escarcha de la cabeza?"), false, false));
            ArrayPush(optIds, 1);
        }
        if qs.GetFact(n"dc_a3_asked_elena") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_mercer_elena", "¿Quién dirige Villa Marfil al otro lado de esa escotilla?"), false, false));
            ArrayPush(optIds, 2);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_mercer_go", "Voy a enchufar a Hex en la consola orbital y abrir ese mamparo."), true, false));
        ArrayPush(optIds, 3);
        this.m_sys.PushDialogHub(n"dc_act03_mercer_orbit", this.m_sys.GetLoc(n"dc_speaker_mercer", "Coronel Mercer"), choices, optIds);
    }

    public final func ShowOrbitalConsoleDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let romDone: Bool = IsDefined(qs) && qs.GetFact(n"dc_a3_orbital_rom_done") > 0;
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;

        if !romDone {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_orb_unlock", "[ROM de Hex] Analizar archivos médicos y soltar escotilla a Villa Marfil"), true, false));
            ArrayPush(optIds, 11);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_orb_crt", "Leer Archivo CRT 1984 (Expedientes #15–#16)"), false, false));
        ArrayPush(optIds, 12);
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_orb_leave", "Desenchufar consola orbital"), false, false));
        ArrayPush(optIds, 13);

        this.m_sys.PushDialogHub(n"dc_act03_orbital_console", this.m_sys.GetLoc(n"dc_hub_a3_console_title", "Consola Coaxial Orbital Solsticio"), choices, optIds);
    }

    public final func ShowElenaDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a3_asked_split") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_elena_split", "Explícame qué ocurrió en 1984 antes de que Escarcha tomara Mnemos."), false, false));
            ArrayPush(optIds, 21);
        }
        if qs.GetFact(n"dc_a3_asked_mercer_v") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_elena_mercer", "¿Sabe Mercer que todo su imperio de Ginebra obedece a una máquina?"), false, false));
            ArrayPush(optIds, 22);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_elena_fight", "[CONFRONTACIÓN] Se acabó el protocolo, Elena. Voy a conectar el sello."), true, false));
        ArrayPush(optIds, 23);
        this.m_sys.PushDialogHub(n"dc_act03_elena", this.m_sys.GetLoc(n"dc_speaker_elena", "Elena Vane-Kuroda"), choices, optIds);
    }

    public final func ShowSealConsoleDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let t2Done: Bool = IsDefined(qs) && qs.GetFact(n"dc_a3_twist2_known") > 0;
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if !t2Done {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_seal_decode", "[ROM de Hex] Extraer la Cuña de Autenticación Pre-Escisión (1984)"), true, false));
            ArrayPush(optIds, 31);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_seal_crt", "Consultar Archivo Villa Marfil (Expedientes #17–#18)"), false, false));
        ArrayPush(optIds, 32);
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a3_seal_leave", "Desconectar consola del sello"), false, false));
        ArrayPush(optIds, 33);
        this.m_sys.PushDialogHub(n"dc_act03_seal_console", this.m_sys.GetLoc(n"dc_hub_a3_seal_title", "Consola del Sello Criogénico (Villa Marfil)"), choices, optIds);
    }

    public final func ReopenDialogHub(ownerTag: CName) -> Void {
        if Equals(ownerTag, n"dc_act03_mercer_orbit") {
            this.ShowMercerOrbitalDialogHub();
        } else if Equals(ownerTag, n"dc_act03_orbital_console") {
            this.ShowOrbitalConsoleDialogHub();
        } else if Equals(ownerTag, n"dc_act03_elena") {
            this.ShowElenaDialogHub();
        } else if Equals(ownerTag, n"dc_act03_seal_console") {
            this.ShowSealConsoleDialogHub();
        }
    }

    public final func HandleDialogOption(ownerTag: CName, optionId: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let steps: array<ref<DeadChannelSpeechStep>>;

        if Equals(ownerTag, n"dc_act03_mercer_orbit") {
            if optionId == 1 {
                qs.SetFact(n"dc_a3_asked_fracture", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_zero_ask_fracture", n"player", n"Cero", scnDialogLineType.Regular, 8.20));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_mercer_fracture", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 13.70));
                this.m_sys.StartSpeechSequence(steps, 401);
                return true;
            }
            if optionId == 2 {
                qs.SetFact(n"dc_a3_asked_elena", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_zero_ask_elena", n"player", n"Cero", scnDialogLineType.Regular, 3.65));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_mercer_elena", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 15.10));
                this.m_sys.StartSpeechSequence(steps, 401);
                return true;
            }
            if optionId == 3 {
                if IsDefined(ts) && IsDefined(player) && ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_SolsticePass")) == 0 {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_SolsticePass"), 1);
                }
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_zero_go_console", n"player", n"Cero", scnDialogLineType.Regular, 4.15));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_mercer_go_console", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 10.50));
                this.m_sys.StartSpeechSequence(steps, 402);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act03_orbital_console") {
            if optionId == 11 {
                qs.SetFact(n"dc_a3_orbital_rom_done", 1);
                this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
                this.m_sys.SyncUnlockedArchiveJournalEntries();
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_hex_orbit_01", n"hex", n"Hex", scnDialogLineType.Holocall, 15.75));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_rime_orbit_02", n"rime", n"Escarcha", scnDialogLineType.Holocall, 9.95));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_hex_orbit_open", n"hex", n"Hex", scnDialogLineType.Holocall, 11.00));
                this.m_sys.StartSpeechSequence(steps, 412);
                return true;
            }
            if optionId == 12 {
                this.m_sys.OpenCrtArchiveTerminal(16, n"None", n"None", 0.00);
                return true;
            }
            if optionId == 13 {
                this.m_sys.m_interactionGuardUntil = EngineTime.ToFloat(GameInstance.GetSimTime(game)) + 0.45;
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act03_elena") {
            if optionId == 21 {
                qs.SetFact(n"dc_a3_asked_split", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_zero_ask_split", n"player", n"Cero", scnDialogLineType.Regular, 5.80));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_elena_split", n"elena", n"Elena Vane-Kuroda", scnDialogLineType.Regular, 18.35));
                this.m_sys.StartSpeechSequence(steps, 420);
                return true;
            }
            if optionId == 22 {
                qs.SetFact(n"dc_a3_asked_mercer_v", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_zero_ask_mercer_villa", n"player", n"Cero", scnDialogLineType.Regular, 4.60));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_elena_mercer", n"elena", n"Elena Vane-Kuroda", scnDialogLineType.Regular, 12.55));
                this.m_sys.StartSpeechSequence(steps, 420);
                return true;
            }
            if optionId == 23 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_zero_demand_seal", n"player", n"Cero", scnDialogLineType.Regular, 6.25));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_elena_order_kuro", n"elena", n"Elena Vane-Kuroda", scnDialogLineType.Regular, 9.25));
                this.m_sys.StartSpeechSequence(steps, 422);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act03_seal_console") {
            if optionId == 31 {
                qs.SetFact(n"dc_a3_twist2_known", 1);
                this.m_sys.PlaySfx(n"dc_sfx_seal_unlock");
                if IsDefined(ts) && IsDefined(player) && ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_IvorySealKey")) == 0 {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_IvorySealKey"), 1);
                }
                this.m_sys.SyncUnlockedArchiveJournalEntries();
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_hex_twist2_01", n"hex", n"Hex", scnDialogLineType.Holocall, 19.25));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_elena_twist2_02", n"elena", n"Elena Vane-Kuroda", scnDialogLineType.Regular, 15.30));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_sable_twist2_03", n"sable", n"Sable", scnDialogLineType.Holocall, 10.60));
                this.m_sys.StartSpeechSequence(steps, 431);
                return true;
            }
            if optionId == 32 {
                this.m_sys.OpenCrtArchiveTerminal(18, n"None", n"None", 0.00);
                return true;
            }
            if optionId == 33 {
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
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;

        if actionId == 401 {
            if qs.GetFact(n"dc_act03_stage") == 2 {
                this.ShowMercerOrbitalDialogHub();
            }
            return;
        }
        if actionId == 402 {
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act3_quest/phase_act3/02_a3_orbital_mercer", 3);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            if IsDefined(player) {
                this.SyncSimStimHudFromState(player, 10, 3, qs);
            }
            return;
        }
        if actionId == 410 || actionId == 411 {
            if qs.GetFact(n"dc_act03_stage") == 3 {
                this.ShowOrbitalConsoleDialogHub();
            }
            return;
        }
        if actionId == 412 {
            qs.SetFact(n"dc_a3_hatch_open", 1);
            this.m_sys.PlaySfx(n"dc_sfx_orbital_hatch");
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act3_quest/phase_act3/03_a3_orbital_rom_console", 4);
            this.m_sys.ShowRelicBanner(n"dc_banner_a3_hatch_open", "[ROM DE HEX] Escotilla orbital liberada — Cruza el mamparo hacia Villa Marfil");
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            if IsDefined(player) {
                this.SyncSimStimHudFromState(player, 10, 4, qs);
            }
            return;
        }
        if actionId == 420 || actionId == 421 {
            if qs.GetFact(n"dc_act03_stage") == 5 {
                this.ShowElenaDialogHub();
            }
            return;
        }
        if actionId == 422 {
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act3_quest/phase_act3/05_a3_confront_elena", 6);
            this.m_sys.PlaySfx(n"dc_sfx_vault_alarm");
            this.m_sys.ShowRelicBanner(n"dc_banner_a3_kuro_duel", "[VILLA MARFIL] Filtro de sangre iniciado — ¡Derrota a Kuro y al Centinela!");
            if IsDefined(player) {
                this.EnsureVillaPropsAndActors(player, 6, qs);
                this.TriggerKuroDuelCombat(player);
                this.SyncSimStimHudFromState(player, 11, 6, qs);
            }
            if !this.m_kuroBarkPlayed {
                this.m_kuroBarkPlayed = true;
                let stepsK: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsK, this.m_sys.MakeSpeechStep(n"dc_a3_kuro_draw", n"kuro", n"Kuro", scnDialogLineType.Regular, 5.15));
                this.m_sys.StartSpeechSequence(stepsK, 0);
            }
            return;
        }
        if actionId == 430 {
            if qs.GetFact(n"dc_act03_stage") == 7 {
                this.ShowSealConsoleDialogHub();
            }
            return;
        }
        if actionId == 431 {
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act3_quest/phase_act3/07_a3_ivory_seal_console", 8);
            this.m_sys.ShowRelicBanner(n"dc_banner_a3_twist2", "[GIRO #2] Cuña Pre-Escisión recuperada — Baja por el ascensor ejecutivo a Kabuki");
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            if IsDefined(player) {
                this.SyncSimStimHudFromState(player, 11, 8, qs);
            }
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
        if postActionId == 401 {
            this.m_orbitalDiagLogged = false;
            this.m_orbitalStreamWaitTicks = 0;
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a3_ready", "[CANAL MUERTO — ACTO III] Aguja Orbital Solsticio");
            if IsDefined(player) {
                this.SyncSimStimHudFromState(player, 10, qs.GetFact(n"dc_act03_stage"), qs);
            }
            this.PlayNarratorOnce(qs, n"dc_a3_narr_orbit", n"dc_a3_narr_orbit", 16.15);
        } else if postActionId == 402 {
            this.m_villaDiagLogged = false;
            this.m_villaStreamWaitTicks = 0;
            this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act3_quest/phase_act3/04_a3_cross_orbital_hatch", 5);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            if IsDefined(player) {
                this.SyncSimStimHudFromState(player, 11, qs.GetFact(n"dc_act03_stage"), qs);
            }
            if qs.GetFact(n"dc_a3_narr_villa") == 0 {
                qs.SetFact(n"dc_a3_narr_villa", 1);
                let stepsV: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsV, this.m_sys.MakeSpeechStep(n"dc_a3_narr_villa", n"v_narr", n"V", scnDialogLineType.Regular, 13.00));
                ArrayPush(stepsV, this.m_sys.MakeSpeechStep(n"dc_a3_sable_villa_watch", n"sable", n"Sable", scnDialogLineType.Regular, 12.70));
                this.m_sys.StartSpeechSequence(stepsV, 0);
            }
        } else if postActionId == 406 {
            this.PlayNarratorOnce(qs, n"dc_a3_narr_outro", n"dc_a3_narr_outro", 17.25);
        }
    }

    // --- Finalización en Kabuki y Recompensa ---

    private final func CompleteAct3InKabuki(player: ref<PlayerPuppet>) -> Void {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);

        this.m_sys.HideSimStimHud();
        if qs.GetFact(n"dc_act03_done") == 0 {
            qs.SetFact(n"dc_act03_done", 1);
            qs.SetFact(n"dc_act03_stage", 9);

            if qs.GetFact(n"dc_act03_rewarded") == 0 {
                qs.SetFact(n"dc_act03_rewarded", 1);
                if IsDefined(ts) && IsDefined(player) {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.money"), 4000);
                    this.m_sys.GiveItemDelayed(t"Items.Preset_Katana_DeadChannel", 1, 1.15);
                }
                let xpEvt: ref<ExperiencePointsEvent> = new ExperiencePointsEvent();
                xpEvt.amount = 1600;
                xpEvt.type = gamedataProficiencyType.Level;
                xpEvt.isDebug = false;
                player.QueueEvent(xpEvt);
            }

            if IsDefined(jm) {
                this.m_sys.DeactivateJournalPinList(this.AllPinPaths());
                jm.ChangeEntryState("quests/side_quest/dead_channel_act3_quest/phase_act3/08_a3_extract_kabuki", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act3_quest/phase_act3/desc_a3_done", "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act3_quest", "gameJournalQuest", gameJournalEntryState.Succeeded, JournalNotifyOption.Notify);
            }
            this.m_sys.ClearMappin();
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a3_done", "[CANAL MUERTO] Acto III completado (+4.000 €$ y katana «Filo de Marfil»)");
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, 406);
        this.m_sys.RequestDelayedCheckpoint(1.80);
    }

    public final func EnterOrbitalSpireSafely(player: ref<PlayerPuppet>, stageTarget: Int32, postActionId: Int32) -> Bool {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return false;
        }
        this.m_sys.SetOrbitalStationActive(true);
        if this.m_sys.HasStaticFloorNear(this.GetOrbitalSpawnPos(), 1310.43, 1.50, 1.80) {
            this.m_pendingOrbitalEntry = false;
            this.m_sys.PrewarmAndTeleport(this.GetOrbitalSpawnPos(), this.GetOrbitalSpawnYaw(), 10, postActionId);
            return true;
        }
        this.m_pendingOrbitalEntry = true;
        this.m_pendingOrbitalStageTarget = stageTarget;
        this.m_pendingOrbitalEntryAt = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
        this.m_sys.ShowRelicBanner(n"dc_msg_orbital_streaming", "[AGUJA SOLSTICIO] Sincronizando esclusa orbital de 1984...");
        return true;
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
        if qs.GetFact(n"dc_act03_done") > 0 {
            qs.SetFact(n"dc_act03_rewarded", 1);
            this.CleanupEntities();
            this.ResetJournalAndFacts();
            qs.SetFact(n"dc_act03_stage", 1);
            this.ActivateObjectiveStage(1, false);
        }
        if qs.GetFact(n"dc_act03_stage") < 2 {
            qs.SetFact(n"dc_act03_stage", 2);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_act3_quest/phase_act3/01_a3_kabuki_solstice", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(2, true);
        }
        return this.EnterOrbitalSpireSafely(player, 2, 401);
    }

    public final func HandleInteraction(kind: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        if !IsDefined(player) || !IsDefined(qs) {
            return false;
        }

        // 300 = Terminal 1986-X en Kabuki cuando Acto II está terminado
        if kind == 300 {
            this.m_sys.ShowKabukiTerminalHub(true, qs.GetFact(n"dc_act03_done") > 0 || qs.GetFact(n"dc_act03_stage") >= 2);
            return true;
        }

        // 301 = Hablar con Coronel Mercer junto al mirador orbital (loc 10)
        if kind == 301 {
            if qs.GetFact(n"dc_a3_mercer_greeted") == 0 {
                qs.SetFact(n"dc_a3_mercer_greeted", 1);
                let steps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a3_mercer_orbit_01", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 12.10));
                this.m_sys.StartSpeechSequence(steps, 401);
            } else {
                this.ShowMercerOrbitalDialogHub();
            }
            return true;
        }

        // 302 = Consultar con Sable en cubierta orbital (loc 10)
        if kind == 302 {
            let stepsS: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(stepsS, this.m_sys.MakeSpeechStep(n"dc_a3_sable_orbit_01", n"sable", n"Sable", scnDialogLineType.Regular, 15.65));
            this.m_sys.StartSpeechSequence(stepsS, 0);
            return true;
        }

        // 303 = Consola Coaxial Orbital en Solsticio (loc 10)
        if kind == 303 {
            if qs.GetFact(n"dc_act03_stage") < 3 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_need_solstice_pass", "[ACCESO RESTRINGIDO] Habla primero con el coronel Mercer junto al ventanal orbital");
                return true;
            }
            this.ShowOrbitalConsoleDialogHub();
            return true;
        }

        // 304 = Escotilla Orbital Presurizada gate_1 -> Villa Marfil (loc 10 -> 11)
        if kind == 304 {
            if qs.GetFact(n"dc_act03_stage") < 4 && qs.GetFact(n"dc_a3_hatch_open") == 0 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_orbital_hatch_locked", "[ESCOTILLA BLOQUEADA] Enchufa la ROM de Hex en la consola coaxial norte");
                return true;
            }
            this.m_sys.PlaySfx(n"dc_sfx_orbital_hatch");
            this.m_sys.SetVillaMarfilLightingActive(true);
            this.m_sys.PrewarmAndTeleport(this.GetVillaSpawnPos(), this.GetVillaSpawnYaw(), 11, 402);
            return true;
        }

        // 305 = Encarar a Tercera Elena Vane-Kuroda en Villa Marfil (loc 11)
        if kind == 305 {
            if qs.GetFact(n"dc_a3_elena_greeted") == 0 {
                qs.SetFact(n"dc_a3_elena_greeted", 1);
                let stepsE: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsE, this.m_sys.MakeSpeechStep(n"dc_a3_elena_01", n"elena", n"Elena Vane-Kuroda", scnDialogLineType.Regular, 17.05));
                this.m_sys.StartSpeechSequence(stepsE, 420);
            } else {
                this.ShowElenaDialogHub();
            }
            return true;
        }

        // 306 = Consola del Sello Criogénico en Villa Marfil (loc 11)
        if kind == 306 {
            if qs.GetFact(n"dc_act03_stage") < 7 && qs.GetFact(n"dc_a3_kuro_down") == 0 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_seal_locked", "[SELLO BLOQUEADO] Confronta a Tercera Elena y derrota a Kuro primero");
                return true;
            }
            this.ShowSealConsoleDialogHub();
            return true;
        }

        // 308 = Ascensor Ejecutivo de Villa Marfil -> Regresar a Kabuki (loc 11 -> 0)
        if kind == 308 {
            if qs.GetFact(n"dc_act03_stage") < 8 {
                this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
                this.m_sys.ShowRelicBanner(n"dc_msg_villa_extract_locked", "[ASCENSOR BLOQUEADO] Descifra la Consola del Sello Criogénico con Hex antes de extraer");
                return true;
            }
            this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
            this.CompleteAct3InKabuki(player);
            return true;
        }

        return false;
    }

    // --- Despliegue Determinista de Escenarios (loc 10 y loc 11) ---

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

    public final func EnsureOrbitalPropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        this.m_sys.SetOrbitalStationActive(true);
        let floorReady: Bool = this.m_sys.HasStaticFloorNear(this.GetOrbitalSpawnPos(), 1310.43, 1.50, 1.80);
        if !floorReady && this.m_orbitalStreamWaitTicks < 12 {
            this.m_orbitalStreamWaitTicks += 1;
            return;
        }

        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_orbitalConsoleId) {
                ses.DespawnTagged(n"DeadChannelOrbitalConsole");
                this.m_orbitalConsoleId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_sensora_vault_deck.ent",
                    this.SafeOrbitalFloorPos(this.GetOrbitalConsolePos()),
                    this.GetOrbitalConsoleYaw(),
                    n"DeadChannelOrbitalConsole"
                );
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_orbitalLogoCoverId) {
                ses.DespawnTagged(n"DeadChannelOrbitalLogoCover");
                let wallHit: Vector4;
                let gotWall: Bool = this.m_sys.FindWallHitAlongRay(
                    new Vector4(4759.60, -1100.20, 1312.20, 1.00),
                    new Vector4(4759.60, -1095.50, 1312.20, 1.00),
                    wallHit
                );
                let wallY: Float = gotWall ? wallHit.Y : -1097.70;
                this.m_orbitalLogoCoverId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_orbital_bulkhead_cover.ent",
                    new Vector4(4759.35, wallY - 0.34, 1310.43, 1.00),
                    0.00,
                    n"DeadChannelOrbitalLogoCover"
                );
                if !this.m_orbitalCoverLogged {
                    this.m_orbitalCoverLogged = true;
                    FTLog("[DeadChannel][Act3] OrbitalLogoCover rayHit=" + ToString(gotWall) + " wallY=" + FloatToStringPrec(wallY, 2));
                }
            }
        }

        let sPos: Vector4 = this.SafeOrbitalFloorPos(this.GetSableOrbitalPos());
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableOrbitalWsId) {
            this.m_sableOrbitalWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_sable_clinic.ent", sPos, this.GetSableOrbitalYaw(), n"DC_WS_A3_SableOrbital");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_sableOrbitalId) {
            this.m_sableOrbitalId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Sable", sPos, this.GetSableOrbitalYaw(), n"DeadChannelSableOrbital", n"default");
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_sableOrbitalId, this.m_sableOrbitalWsId, n"sable_orbital");
        this.m_sys.RefreshAmbientNpcPresence(this.m_sableOrbitalId, n"sable", player);

        let mPos: Vector4 = this.SafeOrbitalFloorPos(this.GetMercerOrbitalPos());
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_mercerOrbitalWsId) {
            this.m_mercerOrbitalWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_mercer_idle.ent", mPos, this.GetMercerOrbitalYaw(), n"DC_WS_A3_MercerOrbital");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_mercerOrbitalId) {
            this.m_mercerOrbitalId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Mercer", mPos, this.GetMercerOrbitalYaw(), n"DeadChannelMercerOrbital", n"default");
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_mercerOrbitalId, this.m_mercerOrbitalWsId, n"mercer_orbital");
        this.m_sys.RefreshAmbientNpcPresence(this.m_mercerOrbitalId, n"mercer", player);

        if !this.m_orbitalDiagLogged && IsDefined(player) {
            this.m_orbitalDiagLogged = true;
            let pp: Vector4 = player.GetWorldPosition();
            let cPos: Vector4 = this.SafeOrbitalFloorPos(this.GetOrbitalConsolePos());
            FTLog("[DeadChannel][Act3] Orbital loc10 stage=" + ToString(stage)
                + " floorReady=" + ToString(floorReady)
                + " pZ=" + FloatToStringPrec(pp.Z, 2)
                + " sZ=" + FloatToStringPrec(sPos.Z, 2)
                + " mZ=" + FloatToStringPrec(mPos.Z, 2)
                + " cZ=" + FloatToStringPrec(cPos.Z, 2));
        }
    }

    private final func TriggerKuroDuelCombat(player: ref<PlayerPuppet>) -> Void {
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !IsDefined(player) {
            return;
        }
        if !this.m_kuroDuelEngaged && EntityID.IsDefined(this.m_kuroId) && des.IsSpawned(this.m_kuroId)
            && EntityID.IsDefined(this.m_villaGuardId) && des.IsSpawned(this.m_villaGuardId) {
            this.m_kuroDuelReady = true;
            this.m_kuroDuelEngaged = true;
            this.m_kuroDuelStartedAt = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
            let kuro: ref<NPCPuppet> = des.GetEntity(this.m_kuroId) as NPCPuppet;
            let guard: ref<NPCPuppet> = des.GetEntity(this.m_villaGuardId) as NPCPuppet;
            this.m_sys.EnsureNpcsMutualFriendlyById(this.m_elenaId, this.m_kuroId);
            this.m_sys.EnsureNpcsMutualFriendlyById(this.m_elenaId, this.m_villaGuardId);
            this.m_sys.MakeNpcHostile(kuro, player);
            this.m_sys.MakeNpcHostile(guard, player);
            this.m_sableVillaCombatActive = true;
            this.m_sys.EngageNpcAsCombatAlly(this.m_sableVillaId, player, this.m_kuroId, this.m_villaGuardId, this.m_elenaId);
        }
    }

    public final func EnsureVillaPropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        this.m_sys.SetVillaMarfilLightingActive(true);
        let upperFloorReady: Bool = this.m_sys.HasStaticFloorNear(this.GetVillaSpawnPos(), 323.25, 1.20, 1.60);
        let lowerFloorReady: Bool = this.m_sys.HasStaticFloorNear(this.GetVillaGuardPos(), 322.25, 1.20, 1.60);
        if (!upperFloorReady || !lowerFloorReady) && this.m_villaStreamWaitTicks < 28 {
            this.m_villaStreamWaitTicks += 1;
            return;
        }

        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
        if IsDefined(ses) && ses.IsReady() && !this.m_sys.IsStaticPropAliveOrSpawning(this.m_villaSealConsoleId) {
            ses.DespawnTagged(n"DeadChannelVillaSealConsole");
            this.m_villaSealConsoleId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_sensora_wiring_console.ent",
                this.SafeVillaFloorPos(this.GetVillaSealConsolePos()),
                this.GetVillaSealConsoleYaw(),
                n"DeadChannelVillaSealConsole"
            );
        }

        let ePos: Vector4 = this.SafeVillaFloorPos(this.GetElenaPos());
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_elenaWsId) {
            this.m_elenaWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_elena_villa.ent", ePos, this.GetElenaYaw(), n"DC_WS_A3_ElenaVilla");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_elenaId) {
            this.m_elenaId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Elena", ePos, this.GetElenaYaw(), n"DeadChannelElena", n"default");
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_elenaId, this.m_elenaWsId, n"elena_villa");
        if IsDefined(des) && EntityID.IsDefined(this.m_elenaId) && des.IsSpawned(this.m_elenaId) {
            let elenaNpc: ref<NPCPuppet> = des.GetEntity(this.m_elenaId) as NPCPuppet;
            this.m_sys.MakeNpcPassiveNeutral(elenaNpc, player);
            this.m_sys.EnsureNpcImmortal(this.m_elenaId, true, n"DeadChannelStorySafe");
        }
        this.m_sys.RefreshAmbientNpcPresence(this.m_elenaId, n"elena", player);

        let sPos: Vector4 = this.SafeVillaFloorPos(this.GetSableVillaPos());
        if IsDefined(des) && EntityID.IsDefined(this.m_sableVillaId) && des.IsSpawned(this.m_sableVillaId) {
            let existingSable: ref<NPCPuppet> = des.GetEntity(this.m_sableVillaId) as NPCPuppet;
            if IsDefined(existingSable) && NotEquals(existingSable.GetRecordID(), t"Character.DeadChannel_SableCombat") {
                this.m_sys.StopNpcWorkspotById(this.m_sableVillaId);
                des.DeleteTagged(n"DeadChannelSableVilla");
                this.m_sableVillaId = new EntityID();
            }
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_sableVillaId) {
            this.m_sableVillaId = this.m_sys.SpawnDynamicNpc(
                t"Character.DeadChannel_SableCombat",
                new Vector4(sPos.X, sPos.Y, sPos.Z + 0.05, 1.00),
                this.GetSableVillaYaw(),
                n"DeadChannelSableVilla",
                n"default"
            );
        }

        let duelPendingOrActive: Bool = stage <= 6 && qs.GetFact(n"dc_a3_kuro_down") == 0;
        let sableInDuel: Bool = stage == 6 && qs.GetFact(n"dc_a3_kuro_down") == 0;
        let sableSpawned: Bool = IsDefined(des) && EntityID.IsDefined(this.m_sableVillaId) && des.IsSpawned(this.m_sableVillaId);
        if duelPendingOrActive {
            if IsDefined(des) && (this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableVillaWsId) || EntityID.IsDefined(des.GetTaggedID(n"DC_WS_A3_SableVilla"))) {
                this.m_sys.StopNpcWorkspotById(this.m_sableVillaId);
                des.DeleteTagged(n"DC_WS_A3_SableVilla");
                this.m_sableVillaWsId = new EntityID();
            }
            if sableInDuel {
                this.m_sableVillaCombatActive = true;
                this.m_sys.EngageNpcAsCombatAlly(this.m_sableVillaId, player, this.m_kuroId, this.m_villaGuardId, this.m_elenaId);
            } else {
                if this.m_sableVillaCombatActive {
                    this.m_sys.DisengageNpcFromCombatAlly(this.m_sableVillaId, player);
                    this.m_sableVillaCombatActive = false;
                    this.m_sableVillaDisengagedAt = nowSim;
                }
                if sableSpawned {
                    this.m_sys.StopNpcWorkspotById(this.m_sableVillaId);
                    this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_sableVillaId) as NPCPuppet, player);
                }
            }
        } else {
            if this.m_sableVillaCombatActive {
                this.m_sys.DisengageNpcFromCombatAlly(this.m_sableVillaId, player);
                this.m_sableVillaCombatActive = false;
                this.m_sableVillaDisengagedAt = nowSim;
            }
            if sableSpawned {
                this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_sableVillaId) as NPCPuppet, player);
            }
            if this.m_sableVillaDisengagedAt <= 0.00 || (nowSim - this.m_sableVillaDisengagedAt) >= 1.80 {
                if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableVillaWsId) {
                    this.m_sableVillaWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_sable_clinic.ent", sPos, this.GetSableVillaYaw(), n"DC_WS_A3_SableVilla");
                }
                this.m_sys.EnsureNpcInWorkspot(this.m_sableVillaId, this.m_sableVillaWsId, n"sable_villa");
                this.m_sys.RefreshAmbientNpcPresence(this.m_sableVillaId, n"sable", player);
            }
        }

        let kPos: Vector4 = this.SafeVillaFloorPos(this.GetKuroPos());
        let gPos: Vector4 = this.SafeVillaFloorPos(this.GetVillaGuardPos());
        let kSpawned: Bool = false;
        let gSpawned: Bool = false;
        if duelPendingOrActive && IsDefined(des) && des.IsReady() {
            if stage < 6 && !this.m_kuroDuelReady && !this.m_kuroDuelEngaged {
                if EntityID.IsDefined(this.m_kuroId) && des.IsSpawned(this.m_kuroId) {
                    let kChk: ref<NPCPuppet> = des.GetEntity(this.m_kuroId) as NPCPuppet;
                    let kChkZOk: Bool = false;
                    if IsDefined(kChk) && !kChk.IsDead() {
                        let kChkPos: Vector4 = kChk.GetWorldPosition();
                        kChkZOk = AbsF(kChkPos.Z - kPos.Z) <= 2.50;
                    }
                    if !kChkZOk {
                        des.DeleteEntity(this.m_kuroId);
                        this.m_kuroId = new EntityID();
                    }
                }
                if EntityID.IsDefined(this.m_villaGuardId) && des.IsSpawned(this.m_villaGuardId) {
                    let gChk: ref<NPCPuppet> = des.GetEntity(this.m_villaGuardId) as NPCPuppet;
                    let gChkZOk: Bool = false;
                    if IsDefined(gChk) && !gChk.IsDead() {
                        let gChkPos: Vector4 = gChk.GetWorldPosition();
                        gChkZOk = AbsF(gChkPos.Z - gPos.Z) <= 2.50;
                    }
                    if !gChkZOk {
                        des.DeleteEntity(this.m_villaGuardId);
                        this.m_villaGuardId = new EntityID();
                    }
                }
            }
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_kuroId) && !this.m_kuroDuelReady {
                this.m_kuroId = this.m_sys.SpawnDynamicNpc(
                    t"Character.DeadChannel_Kuro",
                    new Vector4(kPos.X, kPos.Y, kPos.Z + 0.05, 1.00),
                    this.GetKuroYaw(),
                    n"DeadChannelKuro",
                    n"default"
                );
            }
            if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_villaGuardId) && !this.m_kuroDuelReady {
                this.m_villaGuardId = this.m_sys.SpawnDynamicNpc(
                    t"Character.DeadChannel_VillaGuard",
                    new Vector4(gPos.X, gPos.Y, gPos.Z + 0.05, 1.00),
                    this.GetVillaGuardYaw(),
                    n"DeadChannelVillaGuard",
                    n""
                );
            }
            kSpawned = EntityID.IsDefined(this.m_kuroId) && des.IsSpawned(this.m_kuroId);
            gSpawned = EntityID.IsDefined(this.m_villaGuardId) && des.IsSpawned(this.m_villaGuardId);
            if stage < 6 {
                if kSpawned {
                    this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_kuroId) as NPCPuppet, player);
                }
                if gSpawned {
                    this.m_sys.MakeNpcPassiveNeutral(des.GetEntity(this.m_villaGuardId) as NPCPuppet, player);
                }
                if sableSpawned {
                    this.m_sys.EnsureNpcsMutualFriendlyById(this.m_sableVillaId, this.m_kuroId);
                    this.m_sys.EnsureNpcsMutualFriendlyById(this.m_sableVillaId, this.m_villaGuardId);
                    this.m_sys.EnsureNpcsMutualFriendlyById(this.m_sableVillaId, this.m_elenaId);
                }
            } else {
                if !this.m_kuroDuelReady && kSpawned && gSpawned {
                    this.m_kuroDuelReady = true;
                }
                if this.m_kuroDuelReady && !this.m_kuroDuelEngaged {
                    this.TriggerKuroDuelCombat(player);
                }
                if this.m_kuroDuelEngaged {
                    this.m_sys.EnsureNpcsMutualFriendlyById(this.m_elenaId, this.m_kuroId);
                    this.m_sys.EnsureNpcsMutualFriendlyById(this.m_elenaId, this.m_villaGuardId);
                    let kLive: ref<NPCPuppet> = des.GetEntity(this.m_kuroId) as NPCPuppet;
                    let gLive: ref<NPCPuppet> = des.GetEntity(this.m_villaGuardId) as NPCPuppet;
                    if IsDefined(kLive) && !kLive.IsDead() && !NPCPuppet.IsInCombat(kLive) {
                        this.m_sys.MakeNpcHostile(kLive, player);
                    }
                    if IsDefined(gLive) && !gLive.IsDead() && !NPCPuppet.IsInCombat(gLive) {
                        this.m_sys.MakeNpcHostile(gLive, player);
                    }
                }
            }
        }

        if !this.m_villaDiagLogged && IsDefined(player) && sableSpawned && (!duelPendingOrActive || (kSpawned && gSpawned)) {
            this.m_villaDiagLogged = true;
            let ppV: Vector4 = player.GetWorldPosition();
            let sealLog: Vector4 = this.SafeVillaFloorPos(this.GetVillaSealConsolePos());
            let kLiveZStr: String = "na";
            if kSpawned {
                let kDiagObj: ref<GameObject> = des.GetEntity(this.m_kuroId) as GameObject;
                if IsDefined(kDiagObj) {
                    let kDiagPos: Vector4 = kDiagObj.GetWorldPosition();
                    kLiveZStr = FloatToStringPrec(kDiagPos.Z, 2);
                }
            }
            let gLiveZStr: String = "na";
            if gSpawned {
                let gDiagObj: ref<GameObject> = des.GetEntity(this.m_villaGuardId) as GameObject;
                if IsDefined(gDiagObj) {
                    let gDiagPos: Vector4 = gDiagObj.GetWorldPosition();
                    gLiveZStr = FloatToStringPrec(gDiagPos.Z, 2);
                }
            }
            FTLog("[DeadChannel][Act3] Villa loc11 stage=" + ToString(stage)
                + " upperReady=" + ToString(upperFloorReady)
                + " lowerReady=" + ToString(lowerFloorReady)
                + " pZ=" + FloatToStringPrec(ppV.Z, 2)
                + " sZ=" + FloatToStringPrec(sPos.Z, 2)
                + " kZ=" + kLiveZStr
                + " gZ=" + gLiveZStr
                + " eZ=" + FloatToStringPrec(ePos.Z, 2)
                + " sealZ=" + FloatToStringPrec(sealLog.Z, 2));
        }
    }

    // --- Sincronización de Monitor SimStim y Marcadores ---

    public final func SyncSimStimHudFromState(player: ref<PlayerPuppet>, loc: Int32, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        if loc < 10 {
            this.m_sys.HideSimStimHud();
            return;
        }
        if loc == 10 {
            let hatchReady: Bool = stage >= 4 || (IsDefined(qs) && qs.GetFact(n"dc_a3_hatch_open") > 0);
            this.m_sys.SetSimStimHudState(
                true,
                n"sable",
                this.m_sys.GetLoc(n"dc_simstim_a3_orb_hdr", "SIMSTIM // SOLSTICIO-03 [ÓRBITA]"),
                hatchReady
                    ? this.m_sys.GetLoc(n"dc_sim_a3_hatch_badge", "[ESCOTILLA ON]")
                    : this.m_sys.GetLoc(n"dc_sim_a3_orbit_badge", "[ÓRBITA 1984]"),
                this.m_sys.GetLoc(n"dc_simstim_a3_orb_status", "CUBIERTA ORBITAL // 200 KM ALT"),
                hatchReady
                    ? this.m_sys.GetLoc(n"dc_simstim_a3_orb_hatch", "ESCOTILLA ABIERTA // PASO LIBRE A VILLA MARFIL")
                    : this.m_sys.GetLoc(n"dc_simstim_a3_orb_detail", "DERIVA SINÁPTICA EN MERCER // CONSOLA NORTE"),
                this.m_sys.GetLoc(n"dc_sim_a3_orbit_sig", "COAXIAL PRESURIZADO // SIN WI-FI"),
                false
            );
            return;
        }
        if stage == 6 {
            this.m_sys.SetSimStimHudState(
                true,
                n"sable",
                this.m_sys.GetLoc(n"dc_simstim_a3_villa_hdr", "SIMSTIM // VILLA MARFIL [VIVO]"),
                this.m_sys.GetLoc(n"dc_sim_a3_duel_badge", "[DUELO ACERO]"),
                this.m_sys.GetLoc(n"dc_simstim_a3_villa_duel", "ALERTA: CONTACTO ARMADO — KURO"),
                this.m_sys.GetLoc(n"dc_sim_a3_duel_detail", "DERROTA A KURO Y AL CENTINELA PARA ABRIR EL SELLO"),
                this.m_sys.GetLoc(n"dc_sim_a3_duel_sig", "PORTADORA ROJA // CASA VANE-KURODA"),
                true
            );
            return;
        }
        if stage >= 8 || (IsDefined(qs) && qs.GetFact(n"dc_a3_twist2_known") > 0) {
            this.m_sys.SetSimStimHudState(
                true,
                n"sable",
                this.m_sys.GetLoc(n"dc_simstim_a3_villa_hdr", "SIMSTIM // VILLA MARFIL [VIVO]"),
                this.m_sys.GetLoc(n"dc_sim_a3_t2_badge", "[GIRO #2 OK]"),
                this.m_sys.GetLoc(n"dc_simstim_a3_villa_ex", "CUÑA PRE-ESCISIÓN LISTA // EXTRAER"),
                this.m_sys.GetLoc(n"dc_sim_a3_t2_detail", "REÚNETE CON SABLE EN EL ASCENSOR EJECUTIVO OESTE"),
                this.m_sys.GetLoc(n"dc_sim_a3_t2_sig", "CUÑA RAÍZ 1984 ASEGURADA"),
                false
            );
            return;
        }
        let sealText: String = stage == 7
            ? this.m_sys.GetLoc(n"dc_simstim_a3_villa_seal", "DUELO SUPERADO // CONECTA A HEX AL SELLO")
            : this.m_sys.GetLoc(n"dc_sim_a3_villa_elena", "CONFRONTA A TERCERA ELENA EN EL SALÓN PANORÁMICO");
        this.m_sys.SetSimStimHudState(
            true,
            n"sable",
            this.m_sys.GetLoc(n"dc_simstim_a3_villa_hdr", "SIMSTIM // VILLA MARFIL [VIVO]"),
            this.m_sys.GetLoc(n"dc_sim_a3_villa_badge", "[VILLA MARFIL]"),
            this.m_sys.GetLoc(n"dc_sim_a3_villa_status", "COBERTURA SABLE // ASCENSOR EJECUTIVO"),
            sealText,
            this.m_sys.GetLoc(n"dc_sim_a3_villa_sig", "ENLACE COAXIAL // SIN WI-FI"),
            false
        );
    }

    private final func ResolveLiveCombatPos(primaryId: EntityID, primaryFallback: Vector4, secondaryId: EntityID, secondaryFallback: Vector4, anchorPos: Vector4, engaged: Bool) -> Vector4 {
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
        let qPath: String = "quests/side_quest/dead_channel_act3_quest";
        let pPath: String = "quests/side_quest/dead_channel_act3_quest/phase_act3";
        if stage <= 0 || stage >= 9 {
            this.m_sys.SyncObjectivePinLoop(0, qPath, pPath, "", "", this.AllPinPaths());
            this.m_sys.ClearMappin();
            return;
        }
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage);
        this.m_sys.SyncObjectivePinLoop(300 + stage, qPath, pPath, objPath, pinPath, this.AllPinPaths());

        if stage == 1 || loc == 0 {
            let kabukiPinPos: Vector4 = new Vector4(this.m_kabukiTermPos.X, this.m_kabukiTermPos.Y, this.m_kabukiTermPos.Z + 1.45, 1.00);
            this.m_sys.UpdateDynamicMappin(300 + stage, objPath, stage == 1, kabukiPinPos, n"dc_mappin_a3_kabuki", "Sarcófago 1986-X (Acto III — Aguja Solsticio)");
            return;
        }
        if stage == 2 {
            let mercerPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_mercerOrbitalId, this.SafeOrbitalFloorPos(this.GetMercerOrbitalPos()), 1.50);
            this.m_sys.UpdateDynamicMappin(302, objPath, false, new Vector4(mercerPos.X, mercerPos.Y, mercerPos.Z + 1.85, 1.00), n"dc_mappin_a3_mercer", "Coronel Mercer (Mirador Orbital)");
            return;
        }
        if stage == 3 {
            let cPos: Vector4 = this.SafeOrbitalFloorPos(this.GetOrbitalConsolePos());
            this.m_sys.UpdateDynamicMappin(303, objPath, false, new Vector4(cPos.X, cPos.Y, cPos.Z + 1.55, 1.00), n"dc_mappin_a3_console", "Consola Coaxial Orbital (ROM Hex)");
            return;
        }
        if stage == 4 {
            let hPos: Vector4 = this.SafeOrbitalFloorPos(this.GetOrbitalHatchPos());
            this.m_sys.UpdateDynamicMappin(304, objPath, false, new Vector4(hPos.X, hPos.Y, hPos.Z + 1.60, 1.00), n"dc_mappin_a3_hatch", "Escotilla Orbital -> Villa Marfil");
            return;
        }
        if stage >= 5 && loc == 10 {
            let hPos2: Vector4 = this.SafeOrbitalFloorPos(this.GetOrbitalHatchPos());
            this.m_sys.UpdateDynamicMappin(300 + stage, objPath, false, new Vector4(hPos2.X, hPos2.Y, hPos2.Z + 1.60, 1.00), n"dc_mappin_a3_hatch", "Cruzar Escotilla -> Villa Marfil");
            return;
        }
        if stage == 5 {
            let ePos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_elenaId, this.SafeVillaFloorPos(this.GetElenaPos()), 1.50);
            this.m_sys.UpdateDynamicMappin(305, objPath, false, new Vector4(ePos.X, ePos.Y, ePos.Z + 1.85, 1.00), n"dc_mappin_a3_elena", "Tercera Elena Vane-Kuroda");
            return;
        }
        if stage == 6 {
            let kTargetPos: Vector4 = this.ResolveLiveCombatPos(this.m_kuroId, this.SafeVillaFloorPos(this.GetKuroPos()), this.m_villaGuardId, this.SafeVillaFloorPos(this.GetVillaGuardPos()), this.GetKuroPos(), this.m_kuroDuelEngaged);
            this.m_sys.UpdateDynamicMappin(306, objPath, false, new Vector4(kTargetPos.X, kTargetPos.Y, kTargetPos.Z + 1.85, 1.00), n"dc_mappin_a3_kuro", "Kuro (Duelo de Villa Marfil)");
            return;
        }
        if stage == 7 {
            let sealPos: Vector4 = this.SafeVillaFloorPos(this.GetVillaSealConsolePos());
            this.m_sys.UpdateDynamicMappin(307, objPath, false, new Vector4(sealPos.X, sealPos.Y, sealPos.Z + 1.55, 1.00), n"dc_mappin_a3_seal", "Consola del Sello Criogénico");
            return;
        }
        if stage == 8 {
            let exPos: Vector4 = this.SafeVillaFloorPos(this.GetVillaExtractPos());
            this.m_sys.UpdateDynamicMappin(308, objPath, false, new Vector4(exPos.X, exPos.Y, exPos.Z + 1.65, 1.00), n"dc_mappin_a3_extract", "Ascensor Ejecutivo -> Kabuki");
            return;
        }
        this.m_sys.ClearMappin();
    }

    // --- Bucle Principal de Acto III ---

    public final func Tick(player: ref<PlayerPuppet>, phoneOpen: Bool, fullGameplay: Bool) -> Float {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        if !IsDefined(qs) {
            return 0.70;
        }

        let stage: Int32 = qs.GetFact(n"dc_act03_stage");
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let pPos: Vector4 = player.GetWorldPosition();

        if loc == 0 && this.m_sys.IsDialogActiveForOwner(n"dc_kabuki_terminal") && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) > 36.00 {
            this.m_sys.HideDialogChoices();
        }

        if this.m_pendingOrbitalEntry {
            this.m_sys.SetOrbitalStationActive(true);
            let nowEntry: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            if this.m_sys.HasStaticFloorNear(this.GetOrbitalSpawnPos(), 1310.43, 1.50, 1.80) || (nowEntry - this.m_pendingOrbitalEntryAt) >= 2.50 {
                this.m_pendingOrbitalEntry = false;
                this.m_sys.PrewarmAndTeleport(this.GetOrbitalSpawnPos(), this.GetOrbitalSpawnYaw(), 10, 401);
                return 0.25;
            }
            return 0.15;
        }

        if qs.GetFact(n"dc_act03_done") > 0 {
            this.m_sys.HideSimStimHud();
            this.SyncStageMappin(9, loc, qs);
            if loc == 0 {
                this.EnsureKabukiBridgeSpawned(player);
                if !phoneOpen && !this.m_sys.IsUiBlockingWorldInput() && !this.m_sys.IsDialogActive() && !this.m_sys.IsSpeechBlockingWorldInteraction()
                    && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                    this.m_sys.ShowWorldInteraction(300, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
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
            qs.SetFact(n"dc_act03_stage", 1);
            this.ActivateObjectiveStage(1, true);
            this.m_sys.ShowRelicBanner(n"dc_banner_a3_ready", "[CANAL MUERTO — ACTO III] Pista 3 (Aguja Solsticio y Villa Marfil) lista en 1986-X");
            return 0.45;
        }

        if loc == 11 && pPos.X < -1000.00 {
            qs.SetFact(n"dc_v061_villa_migrated", 1);
            this.CleanupEntities();
            this.m_sys.SetVillaMarfilLightingActive(true);
            this.m_sys.PrewarmAndTeleport(this.GetVillaSpawnPos(), this.GetVillaSpawnYaw(), 11, 0);
            FTLog("[DeadChannel][Act3] Migrated v0.6.0 Konpeki Villa Marfil save -> Westbrook Penthouse (Z=323.25)");
            return 0.25;
        }

        if loc == 0 {
            this.EnsureKabukiBridgeSpawned(player);
            this.m_sys.HideSimStimHud();
        } else if loc == 10 {
            this.EnsureOrbitalPropsAndActors(player, stage, qs);
        } else if loc == 11 {
            this.EnsureVillaPropsAndActors(player, stage, qs);
        }

        this.SyncSimStimHudFromState(player, loc, stage, qs);
        this.SyncStageMappin(stage, loc, qs);

        // Combate Duelo Kuro + Centinela en Villa Marfil (loc == 11, stage == 6)
        if loc == 11 && stage == 6 && this.m_kuroDuelReady {
            let nowSimK: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            let elapsedDuel: Float = this.m_kuroDuelStartedAt > 0.00 ? (nowSimK - this.m_kuroDuelStartedAt) : 0.00;
            if this.m_sys.IsNpcNeutralized(this.m_kuroId, this.GetKuroPos(), elapsedDuel)
                && this.m_sys.IsNpcNeutralized(this.m_villaGuardId, this.GetVillaGuardPos(), elapsedDuel) {
                qs.SetFact(n"dc_a3_kuro_down", 1);
                this.m_sys.DisengageNpcFromCombatAlly(this.m_sableVillaId, player);
                this.m_sableVillaCombatActive = false;
                this.m_sableVillaDisengagedAt = nowSimK;
                this.AdvanceStage(qs, jm, "quests/side_quest/dead_channel_act3_quest/phase_act3/06_a3_defeat_kuro", 7);
                this.m_sys.ShowRelicBanner(n"dc_banner_a3_seal_open", "[VILLA MARFIL] Kuro derrotado — Conecta a Hex en la Consola del Sello Criogénico");
                this.SyncSimStimHudFromState(player, 11, 7, qs);
                let stepsS: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(stepsS, this.m_sys.MakeSpeechStep(n"dc_a3_elena_surrender", n"elena", n"Elena Vane-Kuroda", scnDialogLineType.Regular, 13.20));
                this.m_sys.StartSpeechSequence(stepsS, 0);
                return 0.30;
            }
        }

        if phoneOpen || this.m_sys.IsUiBlockingWorldInput() || this.m_sys.IsDialogActive() || this.m_sys.IsSpeechBlockingWorldInteraction() || this.m_sys.IsNativeInteractionHubBlocking() {
            this.m_sys.HideWorldInteraction();
            return 0.25;
        }

        if loc == 0 {
            if this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(300, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                return 0.14;
            }
        } else if loc == 10 {
            let mIntPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_mercerOrbitalId, this.SafeOrbitalFloorPos(this.GetMercerOrbitalPos()), 1.50);
            if stage <= 3 && this.m_sys.ComputeDistanceSq(pPos, mIntPos) <= 7.84 && AbsF(pPos.Z - mIntPos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(301, n"dc_hub_a3_mercer_title", "Coronel Mercer — Aguja Solsticio", n"dc_act_a3_mercer_talk", "Hablar con el coronel Mercer", true);
                return 0.14;
            }
            let cIntPos: Vector4 = this.SafeOrbitalFloorPos(this.GetOrbitalConsolePos());
            if this.m_sys.ComputeDistanceSq(pPos, cIntPos) <= 6.25 && AbsF(pPos.Z - cIntPos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(303, n"dc_hub_a3_console_title", "Consola Coaxial Orbital Solsticio", n"dc_act_a3_console_use", "Conectar ROM de Hex en consola orbital", false);
                return 0.14;
            }
            let hIntPos: Vector4 = this.SafeOrbitalFloorPos(this.GetOrbitalHatchPos());
            if this.m_sys.ComputeDistanceSq(pPos, hIntPos) <= 7.84 && AbsF(pPos.Z - hIntPos.Z) <= 2.40 {
                if stage < 4 && qs.GetFact(n"dc_a3_hatch_open") == 0 {
                    this.m_sys.ShowWorldInteraction(304, n"dc_hub_a3_hatch_locked", "Escotilla Orbital [BLOQUEADA]", n"dc_act_a3_hatch_locked", "Conecta antes a Hex en la consola coaxial norte", false);
                } else {
                    this.m_sys.ShowWorldInteraction(304, n"dc_hub_a3_hatch_title", "Escotilla Orbital Presurizada", n"dc_act_a3_hatch_cross", "Cruzar escotilla hacia Villa Marfil", false);
                }
                return 0.14;
            }
            let sIntPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_sableOrbitalId, this.SafeOrbitalFloorPos(this.GetSableOrbitalPos()), 1.50);
            if this.m_sys.ComputeDistanceSq(pPos, sIntPos) <= 6.25 && AbsF(pPos.Z - sIntPos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(302, n"dc_hub_a3_sable_title", "Sable — Cubierta Orbital", n"dc_act_a3_sable_talk", "Consultar con Sable", true);
                return 0.14;
            }
        } else if loc == 11 {
            let eIntPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_elenaId, this.SafeVillaFloorPos(this.GetElenaPos()), 1.50);
            if stage == 5 && this.m_sys.ComputeDistanceSq(pPos, eIntPos) <= 9.00 && AbsF(pPos.Z - eIntPos.Z) <= 2.40 {
                this.m_sys.ShowWorldInteraction(305, n"dc_hub_a3_elena_title", "Tercera Elena Vane-Kuroda", n"dc_act_a3_elena_talk", "Encarar a Tercera Elena", true);
                return 0.14;
            }
            let sealIntPos: Vector4 = this.SafeVillaFloorPos(this.GetVillaSealConsolePos());
            if stage >= 5 && stage <= 7 && this.m_sys.ComputeDistanceSq(pPos, sealIntPos) <= 6.25 && AbsF(pPos.Z - sealIntPos.Z) <= 2.40 {
                if stage < 7 && qs.GetFact(n"dc_a3_kuro_down") == 0 {
                    this.m_sys.ShowWorldInteraction(306, n"dc_hub_a3_seal_locked", "Consola del Sello [SELLADA]", n"dc_act_a3_seal_locked", "Habla con Elena y derrota a Kuro primero", false);
                } else {
                    this.m_sys.ShowWorldInteraction(306, n"dc_hub_a3_seal_title", "Consola del Sello Criogénico", n"dc_act_a3_seal_use", "Enchufar ROM de Hex al Sello Criogénico", false);
                }
                return 0.14;
            }
            let exIntPos: Vector4 = this.SafeVillaFloorPos(this.GetVillaExtractPos());
            if stage >= 7 && this.m_sys.ComputeDistanceSq(pPos, exIntPos) <= 7.84 && AbsF(pPos.Z - exIntPos.Z) <= 2.40 {
                if stage < 8 {
                    this.m_sys.ShowWorldInteraction(308, n"dc_hub_a3_extract_locked", "Ascensor Ejecutivo [BLOQUEADO]", n"dc_act_a3_extract_locked", "Descifra primero el Sello Criogénico con Hex", false);
                } else {
                    this.m_sys.ShowWorldInteraction(308, n"dc_hub_a3_extract_title", "Ascensor Ejecutivo de Villa Marfil", n"dc_act_a3_extract_kabuki", "Bajar en el ascensor y regresar a Kabuki", false);
                }
                return 0.14;
            }
        }

        this.m_sys.HideWorldInteraction();
        return 0.22;
    }
}
