// Canal Muerto / Dead Channel — Acto I Completo: Dársena Gris, El Faro Roto, Emboscada y La Clínica
module DeadChannel

public class DeadChannelAct01Handler {
    private let m_sys: wref<DeadChannelSystem>;
    private let m_kabukiTermId: EntityID;
    private let m_kabukiTermPos: Vector4;

    // Props del Acto I en Bar, Callejón Trasero y Clínica
    private let m_barFrontDoorId: EntityID;
    private let m_barBackDoorId: EntityID;
    private let m_sableBoothId: EntityID;
    private let m_relayBoxId: EntityID;
    private let m_hvCapId: EntityID;
    private let m_electrodeConsoleId: EntityID;
    private let m_clinicReturnId: EntityID;
    private let m_clinicMercerDoorId: EntityID;
    private let m_clinicKogaSignId: EntityID;
    private let m_mercerLampId: EntityID;

    // NPCs dinámicos del Acto I (etiquetas separadas por escena para evitar UAF >500m)
    private let m_vaskoId: EntityID;
    private let m_sableBarId: EntityID;
    private let m_sableClinicId: EntityID;
    private let m_kogaId: EntityID;
    private let m_mercerId: EntityID;
    private let m_goroId: EntityID;
    private let m_makoId: EntityID;

    // Anclas invisibles gameObject + workWorkspotResourceComponent (v0.3.6-v0.3.7)
    private let m_vaskoWsId: EntityID;
    private let m_sableWsId: EntityID;
    private let m_kogaWsId: EntityID;
    private let m_mercerWsId: EntityID;
    private let m_sableClinicWsId: EntityID;

    // Estado de la emboscada en el Callejón Trasero
    private let m_ambushReady: Bool;
    private let m_ambushEngaged: Bool;
    private let m_ambushStartedAt: Float;
    private let m_goroBarkPlayed: Bool;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.ResetRuntimeFlags();
    }

    public final func ResetRuntimeFlags() -> Void {
        this.m_kabukiTermId = new EntityID();
        this.m_kabukiTermPos = this.GetKabukiBridgeBasePos();
        this.m_barFrontDoorId = new EntityID();
        this.m_barBackDoorId = new EntityID();
        this.m_sableBoothId = new EntityID();
        this.m_relayBoxId = new EntityID();
        this.m_hvCapId = new EntityID();
        this.m_electrodeConsoleId = new EntityID();
        this.m_clinicReturnId = new EntityID();
        this.m_clinicMercerDoorId = new EntityID();
        this.m_clinicKogaSignId = new EntityID();
        this.m_mercerLampId = new EntityID();
        this.m_vaskoId = new EntityID();
        this.m_sableBarId = new EntityID();
        this.m_sableClinicId = new EntityID();
        this.m_kogaId = new EntityID();
        this.m_mercerId = new EntityID();
        this.m_goroId = new EntityID();
        this.m_makoId = new EntityID();
        this.m_vaskoWsId = new EntityID();
        this.m_sableWsId = new EntityID();
        this.m_kogaWsId = new EntityID();
        this.m_mercerWsId = new EntityID();
        this.m_sableClinicWsId = new EntityID();
        this.m_ambushReady = false;
        this.m_ambushEngaged = false;
        this.m_ambushStartedAt = 0.00;
        this.m_goroBarkPlayed = false;
    }

    public final func GetVaskoId() -> EntityID = this.m_vaskoId;
    public final func GetSableBarId() -> EntityID = this.m_sableBarId;
    public final func GetSableClinicId() -> EntityID = this.m_sableClinicId;
    public final func GetKogaId() -> EntityID = this.m_kogaId;
    public final func GetMercerId() -> EntityID = this.m_mercerId;

    public final func GetKabukiBridgeBasePos() -> Vector4 = new Vector4(-1148.55, 1659.40, 22.80, 1.00);
    public final func GetAlleyWestDoorPos() -> Vector4 = new Vector4(-1124.20, 1759.00, 680.00, 1.00);
    public final func GetAlleyEastDoorPos() -> Vector4 = new Vector4(-1115.80, 1773.25, 680.00, 1.00);
    public final func GetBarFrontDoorPos() -> Vector4 = new Vector4(1617.60, -800.60, 53.84, 1.00);
    public final func GetBarBackDoorPos() -> Vector4 = new Vector4(1636.60, -793.50, 53.84, 1.00);
    public final func GetSableBoothPos() -> Vector4 = new Vector4(1638.24, -793.78, 54.80, 1.00);
    public final func GetVaskoPos() -> Vector4 = new Vector4(1634.08, -800.48, 53.81, 1.00);
    public final func GetVaskoYaw() -> Float = 15.00;
    public final func GetSableBarPos() -> Vector4 = new Vector4(1639.01, -794.04, 54.01, 1.00);
    public final func GetSableBarYaw() -> Float = 111.70;
    public final func GetPlayerSableBoothPos() -> Vector4 = new Vector4(1637.74, -794.71, 54.01, 1.00);
    public final func GetPlayerSableBoothYaw() -> Float = -63.00;
    public final func GetRelayBoxPos() -> Vector4 = new Vector4(-1672.50, 2385.75, 18.22, 1.00);
    public final func GetHvCapPos() -> Vector4 = new Vector4(-1676.80, 2388.20, 18.20, 1.00);
    public final func GetGoroPos() -> Vector4 = new Vector4(-1675.20, 2386.50, 18.22, 1.00);
    public final func GetMakoPos() -> Vector4 = new Vector4(-1677.60, 2386.90, 18.22, 1.00);
    public final func GetYardAnchorPos() -> Vector4 = new Vector4(-1676.80, 2388.20, 18.22, 1.00);
    public final func GetClinicOuterDoorPos() -> Vector4 = new Vector4(-1681.20, 2387.10, 18.25, 1.00);
    public final func GetClinicKogaSignPos() -> Vector4 = new Vector4(-1682.51, 2388.02, 21.78, 1.00);
    public final func GetKogaPos() -> Vector4 = new Vector4(-1685.05, 2380.45, 18.35, 1.00);
    public final func GetKogaYaw() -> Float = 161.00;
    public final func GetClinicToMercerDoorPos() -> Vector4 = new Vector4(-1682.05, 2383.22, 18.35, 1.00);
    public final func GetClinicToMercerTriggerPos() -> Vector4 = new Vector4(-1682.44, 2382.99, 18.35, 1.00);
    public final func GetSableClinicPos() -> Vector4 = new Vector4(1660.95, -789.85, 49.84, 1.00);
    public final func GetSableClinicYaw() -> Float = -25.00;
    public final func GetMercerPos() -> Vector4 = new Vector4(1663.07, -789.99, 49.84, 1.00);
    public final func GetMercerYaw() -> Float = 25.00;
    public final func GetMercerRoomExitDoorPos() -> Vector4 = new Vector4(1661.67, -786.52, 49.84, 1.00);
    public final func GetMercerRoomBackExitPos() -> Vector4 = new Vector4(1662.20, -792.20, 49.84, 1.00);
    public final func GetSurgicalChairPos() -> Vector4 = new Vector4(-1685.30, 2378.30, 18.35, 1.00);
    public final func GetSurgicalChairYaw() -> Float = -40.00;
    public final func GetElectrodeConsolePos() -> Vector4 = new Vector4(-1681.80, 2381.40, 18.34, 1.00);
    public final func GetClinicReturnPos() -> Vector4 = new Vector4(-1684.10, 2385.50, 18.34, 1.00);

    private final func AllPinPaths() -> array<String> {
        return [
            "quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return/mp_a1_kabuki"
        ];
    }

    public final func CleanupEntities() -> Void {
        if IsDefined(this.m_sys) {
            this.m_sys.StopNpcWorkspotById(this.m_vaskoId);
            this.m_sys.StopNpcWorkspotById(this.m_sableBarId);
            this.m_sys.StopNpcWorkspotById(this.m_sableClinicId);
            this.m_sys.StopNpcWorkspotById(this.m_kogaId);
            this.m_sys.StopNpcWorkspotById(this.m_mercerId);
            this.m_sys.StandPlayerUpFromSurgicalChair();
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelKabukiBridge");
            ses.DespawnTagged(n"DeadChannelBarFrontDoor");
            ses.DespawnTagged(n"DeadChannelBarBackDoor");
            ses.DespawnTagged(n"DeadChannelSableBooth");
            ses.DespawnTagged(n"DeadChannelAlleyRelayBox");
            ses.DespawnTagged(n"DeadChannelAlleyHVCap");
            ses.DespawnTagged(n"DeadChannelClinicConsole");
            ses.DespawnTagged(n"DeadChannelClinicReturn");
            ses.DespawnTagged(n"DeadChannelClinicMercerDoor");
            ses.DespawnTagged(n"DeadChannelClinicKogaSign");
            ses.DespawnTagged(n"DeadChannelClinicSurgicalRig");
            ses.DespawnTagged(n"DeadChannelMercerLamp");
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            des.DeleteTagged(n"DeadChannelVasko");
            des.DeleteTagged(n"DeadChannelSableBar");
            des.DeleteTagged(n"DeadChannelSableClinic");
            des.DeleteTagged(n"DeadChannelSable");
            des.DeleteTagged(n"DeadChannelKoga");
            des.DeleteTagged(n"DeadChannelMercer");
            des.DeleteTagged(n"DeadChannelGoro");
            des.DeleteTagged(n"DeadChannelMako");
            des.DeleteTagged(n"DeadChannelWorkspot");
            des.DeleteTagged(n"DeadChannelPlayerChairWS");
        }
        if IsDefined(this.m_sys) {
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
                "quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return/desc_a1_01",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/02_a1_payphone_chain/desc_a1_02",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/03_a1_broken_beacon/desc_a1_03",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/04_a1_meet_sable/desc_a1_04",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/05_a1_back_alley/desc_a1_05",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/06_a1_nerve_clinic/desc_a1_06",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/07_a1_mercer_contract/desc_a1_07",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/08_a1_electrode_and_return/desc_a1_08",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/desc_a1_done"
            ];
            for dp in descPaths {
                jm.ChangeEntryState(dp, "gameJournalQuestDescription", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            let objPaths: array<String> = [
                "quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/02_a1_payphone_chain",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/03_a1_broken_beacon",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/04_a1_meet_sable",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/05_a1_back_alley",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/06_a1_nerve_clinic",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/07_a1_mercer_contract",
                "quests/side_quest/dead_channel_act1_quest/phase_act1/08_a1_electrode_and_return"
            ];
            for op in objPaths {
                jm.ChangeEntryState(op, "gameJournalQuestObjective", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1", "gameJournalQuestPhase", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest", "gameJournalQuest", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("onscreens/dead_channel_shards/dc_shard_a1_koga_report", "gameJournalOnscreen", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("onscreens/dead_channel_shards/dc_shard_a1_sensora_brief", "gameJournalOnscreen", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
        }

        if IsDefined(qs) {
            qs.SetFact(n"dc_act01_stage", 0);
            qs.SetFact(n"dc_act01_done", 0);
            qs.SetFact(n"dc_a1_phone_greeted", 0);
            qs.SetFact(n"dc_a1_vasko_greeted", 0);
            qs.SetFact(n"dc_a1_sable_greeted", 0);
            qs.SetFact(n"dc_a1_mercer_greeted", 0);
            qs.SetFact(n"dc_a1_asked_bar", 0);
            qs.SetFact(n"dc_a1_asked_vasko_yard", 0);
            qs.SetFact(n"dc_a1_asked_vasko_sable", 0);
            qs.SetFact(n"dc_a1_asked_sable", 0);
            qs.SetFact(n"dc_a1_asked_sable_clara", 0);
            qs.SetFact(n"dc_a1_relay_used", 0);
            qs.SetFact(n"dc_a1_asked_patron", 0);
            qs.SetFact(n"dc_a1_asked_cut", 0);
            qs.SetFact(n"dc_act01_stance", 0);
            qs.SetFact(n"dc_a1_electrode_ok", 0);
            qs.SetFact(n"dc_a1_narr_alley", 0);
            qs.SetFact(n"dc_a1_narr_bar", 0);
            qs.SetFact(n"dc_a1_narr_yard", 0);
            qs.SetFact(n"dc_a1_narr_clinic", 0);
            qs.SetFact(n"dc_a1_narr_outro", 0);
            qs.SetFact(n"dc_a1_narr_after_sable", 0);
            qs.SetFact(n"dc_a1_narr_yard_after", 0);
            qs.SetFact(n"dc_a1_narr_after_surgery", 0);
            qs.SetFact(n"dc_a1_narr_mercer_room", 0);
        }
    }

    private final func ResolveStageObjAndDesc(stage: Int32, out objPath: String, out descPath: String) -> Void {
        if stage == 1 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return/desc_a1_01";
        } else if stage == 2 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/02_a1_payphone_chain";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/02_a1_payphone_chain/desc_a1_02";
        } else if stage == 3 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/03_a1_broken_beacon";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/03_a1_broken_beacon/desc_a1_03";
        } else if stage == 4 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/04_a1_meet_sable";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/04_a1_meet_sable/desc_a1_04";
        } else if stage == 5 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/05_a1_back_alley";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/05_a1_back_alley/desc_a1_05";
        } else if stage == 6 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/06_a1_nerve_clinic";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/06_a1_nerve_clinic/desc_a1_06";
        } else if stage == 7 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/07_a1_mercer_contract";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/07_a1_mercer_contract/desc_a1_07";
        } else if stage == 8 {
            objPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/08_a1_electrode_and_return";
            descPath = "quests/side_quest/dead_channel_act1_quest/phase_act1/08_a1_electrode_and_return/desc_a1_08";
        } else {
            objPath = "";
            descPath = "";
        }
    }

    private final func ResolveStagePinPath(stage: Int32, loc: Int32, qs: ref<QuestsSystem>) -> String {
        if stage == 1 {
            return "quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return/mp_a1_kabuki";
        }
        return "";
    }

    public final func ActivateObjectiveStage(stage: Int32, notify: Bool) -> Void {
        if !IsDefined(this.m_sys) || stage < 1 || stage > 8 {
            return;
        }
        let questPath: String = "quests/side_quest/dead_channel_act1_quest";
        let phasePath: String = "quests/side_quest/dead_channel_act1_quest/phase_act1";
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let pinPath: String = this.ResolveStagePinPath(stage, loc, qs);
        this.m_sys.ActivateObjectiveWithPin(100 + stage, questPath, phasePath, objPath, pinPath, descPath, this.AllPinPaths(), notify);
    }

    // --- Menús de Diálogo Nativos del Acto I ---

    public final func ShowPayphoneDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a1_asked_bar") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_phone_who", "¿Por qué me mandas a una taberna en lugar de explicármelo directamente por cable?"), false, false));
            ArrayPush(optIds, 1);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_phone_go", "Entendido. Cruzo el arco oeste hacia «El Faro Roto»."), true, false));
        ArrayPush(optIds, 2);
        this.m_sys.PushDialogHub(n"dc_act01_payphone", this.m_sys.GetLoc(n"dc_speaker_rime", "Escarcha"), choices, optIds);
    }

    public final func ShowVaskoDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a1_asked_vasko_yard") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_vasko_yard", "¿De quién es la escolta armada del callejón trasero?"), false, false));
            ArrayPush(optIds, 31);
        }
        if qs.GetFact(n"dc_a1_asked_vasko_sable") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_vasko_sable", "¿Quién es exactamente esta mujer de ópticas selladas que espera dentro?"), false, false));
            ArrayPush(optIds, 32);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_vasko_go", "Gracias por el aviso, Vasko. Voy al reservado norte a hablar con Sable."), true, false));
        ArrayPush(optIds, 33);
        this.m_sys.PushDialogHub(n"dc_act01_vasko", this.m_sys.GetLoc(n"dc_speaker_vasko", "Vasko"), choices, optIds);
    }

    public final func ShowSableBarDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a1_asked_sable") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_sable_eyes", "Ópticas selladas, cero red inalámbrica... ¿Qué papel juega exactamente División Ginebra aquí?"), false, false));
            ArrayPush(optIds, 11);
        }
        if qs.GetFact(n"dc_a1_asked_sable_clara") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_sable_clara", "Llevas el mismo código de carga aérea que Clara... ¿Dónde está ella y qué ocultáis?"), false, false));
            ArrayPush(optIds, 13);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_sable_go", "Dame la llave de cobre. Despejaré el callejón y nos vemos en la clínica de Koga."), true, false));
        ArrayPush(optIds, 12);
        this.m_sys.PushDialogHub(n"dc_act01_sable_bar", this.m_sys.GetLoc(n"dc_speaker_sable", "Sable"), choices, optIds);
    }

    public final func ShowMercerDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_a1_asked_patron") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_mercer_who", "¿Quién firma el fideicomiso de Ginebra que paga una cirugía tan cara?"), false, false));
            ArrayPush(optIds, 21);
        }
        if qs.GetFact(n"dc_a1_asked_cut") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_mercer_tox", "Koga halló cortes quirúrgicos junto a la toxina. ¿Tu patrón ordenó eso también?"), false, false));
            ArrayPush(optIds, 22);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_mercer_deal", "Trato hecho. Mantén mi parte limpia y prepara el enlace hacia Sensora."), true, false));
        ArrayPush(optIds, 23);
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_a1_mercer_skeptic", "Haré el golpe a Sensora, pero por respuestas sobre Clara, no porque me fíe de ti."), true, false));
        ArrayPush(optIds, 24);
        this.m_sys.PushDialogHub(n"dc_act01_mercer", this.m_sys.GetLoc(n"dc_speaker_mercer", "Coronel Mercer"), choices, optIds);
    }

    public final func ReopenDialogHub(ownerTag: CName) -> Void {
        if Equals(ownerTag, n"dc_act01_payphone") {
            this.ShowPayphoneDialogHub();
        } else if Equals(ownerTag, n"dc_act01_vasko") {
            this.ShowVaskoDialogHub();
        } else if Equals(ownerTag, n"dc_act01_sable_bar") {
            this.ShowSableBarDialogHub();
        } else if Equals(ownerTag, n"dc_act01_mercer") {
            this.ShowMercerDialogHub();
        }
    }

    public final func HandleDialogOption(ownerTag: CName, optionId: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let steps: array<ref<DeadChannelSpeechStep>>;

        if Equals(ownerTag, n"dc_act01_payphone") {
            if optionId == 1 {
                qs.SetFact(n"dc_a1_asked_bar", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_bar", n"player", n"Cero", scnDialogLineType.Regular, 8.04));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_rime_ans_bar", n"rime", n"Escarcha", scnDialogLineType.Regular, 15.78));
                this.m_sys.StartSpeechSequence(steps, 211);
                return true;
            }
            if optionId == 2 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_accept_bar", n"player", n"Cero", scnDialogLineType.Regular, 6.74));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_rime_bar_outro", n"rime", n"Escarcha", scnDialogLineType.Regular, 9.40));
                this.m_sys.StartSpeechSequence(steps, 212);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act01_vasko") {
            if optionId == 31 {
                qs.SetFact(n"dc_a1_asked_vasko_yard", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_vasko", n"player", n"Cero", scnDialogLineType.Regular, 6.52));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_vasko_warn", n"vasko", n"Vasko", scnDialogLineType.Regular, 32.40));
                this.m_sys.StartSpeechSequence(steps, 221);
                return true;
            }
            if optionId == 32 {
                qs.SetFact(n"dc_a1_asked_vasko_sable", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_vasko_sable", n"player", n"Cero", scnDialogLineType.Regular, 7.25));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_vasko_ans_sable", n"vasko", n"Vasko", scnDialogLineType.Regular, 38.26));
                this.m_sys.StartSpeechSequence(steps, 222);
                return true;
            }
            if optionId == 33 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_vasko_bye", n"player", n"Cero", scnDialogLineType.Regular, 6.72));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_vasko_bye", n"vasko", n"Vasko", scnDialogLineType.Regular, 10.12));
                this.m_sys.StartSpeechSequence(steps, 220);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act01_sable_bar") {
            if optionId == 11 {
                qs.SetFact(n"dc_a1_asked_sable", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_sable", n"player", n"Cero", scnDialogLineType.Regular, 10.52));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_sable_ans_eyes", n"sable", n"Sable", scnDialogLineType.Regular, 25.32));
                this.m_sys.StartSpeechSequence(steps, 231);
                return true;
            }
            if optionId == 13 {
                qs.SetFact(n"dc_a1_asked_sable_clara", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_sable_clara", n"player", n"Cero", scnDialogLineType.Regular, 11.54));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_sable_ans_clara", n"sable", n"Sable", scnDialogLineType.Regular, 24.34));
                this.m_sys.StartSpeechSequence(steps, 233);
                return true;
            }
            if optionId == 12 {
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_accept_alley", n"player", n"Cero", scnDialogLineType.Regular, 13.40));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_sable_bar_outro", n"sable", n"Sable", scnDialogLineType.Regular, 17.51));
                this.m_sys.StartSpeechSequence(steps, 232);
                return true;
            }
            return false;
        }

        if Equals(ownerTag, n"dc_act01_mercer") {
            if optionId == 21 {
                qs.SetFact(n"dc_a1_asked_patron", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_patron", n"player", n"Cero", scnDialogLineType.Regular, 8.84));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_mercer_ans_patron", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 28.24));
                this.m_sys.StartSpeechSequence(steps, 251);
                return true;
            }
            if optionId == 22 {
                qs.SetFact(n"dc_a1_asked_cut", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_cut", n"player", n"Cero", scnDialogLineType.Regular, 10.53));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_mercer_ans_cut", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 20.44));
                this.m_sys.StartSpeechSequence(steps, 252);
                return true;
            }
            if optionId == 23 {
                qs.SetFact(n"dc_act01_stance", 1);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_deal_accept", n"player", n"Cero", scnDialogLineType.Regular, 8.08));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_mercer_seal", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 12.76));
                this.m_sys.StartSpeechSequence(steps, 253);
                return true;
            }
            if optionId == 24 {
                qs.SetFact(n"dc_act01_stance", 2);
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_deal_skeptic", n"player", n"Cero", scnDialogLineType.Regular, 7.97));
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_mercer_seal", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 12.76));
                this.m_sys.StartSpeechSequence(steps, 253);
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
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;

        if actionId == 201 || actionId == 211 {
            if qs.GetFact(n"dc_act01_stage") == 2 {
                this.ShowPayphoneDialogHub();
            }
            return;
        }
        if actionId == 212 {
            qs.SetFact(n"dc_a1_phone_greeted", 0);
            if qs.GetFact(n"dc_act01_stage") < 3 {
                qs.SetFact(n"dc_act01_stage", 3);
                if IsDefined(jm) {
                    jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/02_a1_payphone_chain", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                }
                this.ActivateObjectiveStage(3, true);
            }
            return;
        }
        if actionId == 215 || actionId == 221 || actionId == 222 {
            if qs.GetFact(n"dc_act01_stage") == 3 {
                this.ShowVaskoDialogHub();
            }
            return;
        }
        if actionId == 220 {
            qs.SetFact(n"dc_a1_vasko_greeted", 0);
            if qs.GetFact(n"dc_act01_stage") < 4 {
                qs.SetFact(n"dc_act01_stage", 4);
                if IsDefined(jm) {
                    jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/03_a1_broken_beacon", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                }
                this.ActivateObjectiveStage(4, true);
            }
            return;
        }
        if actionId == 230 || actionId == 231 || actionId == 233 {
            if qs.GetFact(n"dc_act01_stage") == 4 {
                this.ShowSableBarDialogHub();
            }
            return;
        }
        if actionId == 232 {
            this.m_sys.StandPlayerUpFromSurgicalChair();
            qs.SetFact(n"dc_a1_sable_greeted", 0);
            if IsDefined(ts) && IsDefined(player) && ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_AlleyRelayKey")) == 0 {
                ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_AlleyRelayKey"), 1);
            }
            if qs.GetFact(n"dc_act01_stage") < 5 {
                qs.SetFact(n"dc_act01_stage", 5);
                if IsDefined(jm) {
                    jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/04_a1_meet_sable", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                }
                this.ActivateObjectiveStage(5, true);
            }
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            return;
        }
        if actionId == 240 {
            this.m_sys.StandPlayerUpFromSurgicalChair();
            if IsDefined(player) && this.m_sys.ComputeDistanceSq(player.GetWorldPosition(), this.GetSurgicalChairPos()) <= 2.25 {
                let standAng: EulerAngles;
                standAng.Yaw = -38.00;
                GameInstance.GetTeleportationFacility(game).Teleport(player, new Vector4(-1684.80, 2379.20, 18.35, 1.00), standAng);
            }
            if IsDefined(jm) {
                jm.ChangeEntryState("onscreens/dead_channel_shards/dc_shard_a1_koga_report", "gameJournalOnscreen", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/06_a1_nerve_clinic", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.m_sys.ShowRelicBanner(n"dc_banner_a1_surgery", "[CLÍNICA NERVIOSA] Reparación sináptica completada — Informe de Koga guardado");
            if qs.GetFact(n"dc_act01_stage") < 7 {
                qs.SetFact(n"dc_act01_stage", 7);
                this.ActivateObjectiveStage(7, true);
            }
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            return;
        }
        if actionId == 250 || actionId == 251 || actionId == 252 {
            if qs.GetFact(n"dc_act01_stage") == 7 {
                this.ShowMercerDialogHub();
            }
            return;
        }
        if actionId == 253 {
            qs.SetFact(n"dc_a1_mercer_greeted", 0);
            if IsDefined(ts) && IsDefined(player) && ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_SensoraTape")) == 0 {
                ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_SensoraTape"), 1);
            }
            if IsDefined(jm) {
                jm.ChangeEntryState("onscreens/dead_channel_shards/dc_shard_a1_sensora_brief", "gameJournalOnscreen", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/07_a1_mercer_contract", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.m_sys.ShowRelicBanner(n"dc_banner_a1_contract", "[EXPEDIENTE ACTO I] Cinta de Sensora recogida — Sal por el fondo hacia Kabuki");
            if qs.GetFact(n"dc_act01_stage") < 8 {
                qs.SetFact(n"dc_act01_stage", 8);
                this.ActivateObjectiveStage(8, true);
            }
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            return;
        }
    }

    private final func SnapToGround(pos: Vector4) -> Vector4 {
        let zg: Float = this.m_sys.FindGroundZ(pos);
        if AbsF(zg - pos.Z) <= 0.65 {
            return new Vector4(pos.X, pos.Y, zg, 1.00);
        }
        return pos;
    }

    private final func PlayNarratorOnce(qs: ref<QuestsSystem>, factName: CName, eventName: CName, duration: Float) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(qs) || qs.GetFact(factName) > 0 {
            return;
        }
        qs.SetFact(factName, 1);
        let steps: array<ref<DeadChannelSpeechStep>>;
        ArrayPush(steps, this.m_sys.MakeSpeechStep(eventName, n"narrator", n"Narrador", scnDialogLineType.Regular, duration));
        this.m_sys.StartSpeechSequence(steps, 0);
    }

    public final func OnPostTeleport(postActionId: Int32) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        if postActionId == 201 {
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            this.m_sys.ShowRelicBanner(n"dc_banner_a1_start", "[CANAL MUERTO — ACTO I] Contesta la cabina telefónica que suena en Dársena Gris");
        } else if postActionId == 206 {
            this.PlayNarratorOnce(qs, n"dc_a1_narr_outro", n"dc_narr_a1_outro", 27.08);
        } else if postActionId == 207 {
            this.m_sys.SyncUnlockedArchiveJournalEntries();
        }
    }

    private final func CompleteAct1InKabuki(player: ref<PlayerPuppet>) -> Void {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);

        if qs.GetFact(n"dc_act01_done") == 0 {
            qs.SetFact(n"dc_act01_done", 1);
            qs.SetFact(n"dc_act01_stage", 9);

            if qs.GetFact(n"dc_act01_rewarded") == 0 {
                qs.SetFact(n"dc_act01_rewarded", 1);
                if IsDefined(ts) && IsDefined(player) {
                    ts.GiveItem(player, ItemID.FromTDBID(t"Items.money"), 2500);
                    this.m_sys.GiveItemDelayed(t"Items.Preset_Kenshin_DeadChannel", 1, 1.15);
                }

                let xpEvt: ref<ExperiencePointsEvent> = new ExperiencePointsEvent();
                xpEvt.amount = 850;
                xpEvt.type = gamedataProficiencyType.Level;
                xpEvt.isDebug = false;
                player.QueueEvent(xpEvt);
            }

            if IsDefined(jm) {
                this.m_sys.DeactivateJournalPinList(this.AllPinPaths());
                jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/08_a1_electrode_and_return", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/desc_a1_done", "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
                jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest", "gameJournalQuest", gameJournalEntryState.Succeeded, JournalNotifyOption.Notify);
            }
            this.m_sys.ClearMappin();
            this.m_sys.ShowRelicBanner(n"dc_banner_a1_complete", "[CANAL MUERTO] Acto I completado (+2.500 €$ y «Espejo de Sable»)");
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, 206);
        this.m_sys.RequestDelayedCheckpoint(1.80);
    }

    private final func TriggerRelayCapacitorSurge(player: ref<PlayerPuppet>) -> Void {
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if !IsDefined(qs) || qs.GetFact(n"dc_a1_relay_used") > 0 {
            return;
        }
        qs.SetFact(n"dc_a1_relay_used", 1);
        this.m_sys.PlaySfx(n"dc_sfx_relay_surge");
        this.m_sys.ShowRelicBanner(n"dc_banner_a1_relay_boom", "[RELÉ DE COBRE] Sobrecarga eléctrica en el patio — ¡Goro y Mako alcanzados!");

        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelAlleyHVCap");
        }
        this.m_hvCapId = new EntityID();

        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        let poolSys: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(game);
        if IsDefined(des) && IsDefined(poolSys) && IsDefined(player) {
            if EntityID.IsDefined(this.m_makoId) && des.IsSpawned(this.m_makoId) {
                let mako: ref<NPCPuppet> = des.GetEntity(this.m_makoId) as NPCPuppet;
                if IsDefined(mako) && !mako.IsDead() {
                    StatusEffectHelper.ApplyStatusEffect(mako, t"BaseStatusEffect.Overload");
                    StatusEffectHelper.ApplyStatusEffect(mako, t"BaseStatusEffect.Electrocuted");
                    poolSys.RequestChangingStatPoolValue(Cast<StatsObjectID>(mako.GetEntityID()), gamedataStatPoolType.Health, -100.00, player, true, true);
                }
            }
            if EntityID.IsDefined(this.m_goroId) && des.IsSpawned(this.m_goroId) {
                let goro: ref<NPCPuppet> = des.GetEntity(this.m_goroId) as NPCPuppet;
                if IsDefined(goro) && !goro.IsDead() {
                    StatusEffectHelper.ApplyStatusEffect(goro, t"BaseStatusEffect.Overload");
                    StatusEffectHelper.ApplyStatusEffect(goro, t"BaseStatusEffect.Electrocuted");
                    poolSys.RequestChangingStatPoolValue(Cast<StatsObjectID>(goro.GetEntityID()), gamedataStatPoolType.Health, -65.00, player, true, true);
                }
            }
        }
        this.m_ambushReady = true;
        this.EngageAmbushCombat(player);
    }

    private final func EngageAmbushCombat(player: ref<PlayerPuppet>) -> Void {
        if this.m_ambushEngaged || !IsDefined(player) {
            return;
        }
        this.m_ambushEngaged = true;
        this.m_ambushStartedAt = EngineTime.ToFloat(GameInstance.GetSimTime(this.m_sys.GetGameInstance()));
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            if EntityID.IsDefined(this.m_goroId) && des.IsSpawned(this.m_goroId) {
                let goro: ref<NPCPuppet> = des.GetEntity(this.m_goroId) as NPCPuppet;
                this.m_sys.MakeNpcHostile(goro, player);
                if !this.m_goroBarkPlayed && IsDefined(goro) && !goro.IsDead() && !this.m_sys.m_isPlayingDialogueSequence {
                    this.m_goroBarkPlayed = true;
                    let steps: array<ref<DeadChannelSpeechStep>>;
                    ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_goro_bark", n"goro", n"Goro", scnDialogLineType.Regular, 8.59));
                    this.m_sys.StartSpeechSequence(steps, 0);
                }
            }
            if EntityID.IsDefined(this.m_makoId) && des.IsSpawned(this.m_makoId) {
                let mako: ref<NPCPuppet> = des.GetEntity(this.m_makoId) as NPCPuppet;
                this.m_sys.MakeNpcHostile(mako, player);
            }
        }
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
        this.m_sys.PlaySfx(n"dc_sfx_tape_boot");
        if qs.GetFact(n"dc_act01_done") > 0 {
            qs.SetFact(n"dc_act01_rewarded", 1);
            this.CleanupEntities();
            this.ResetJournalAndFacts();
            qs.SetFact(n"dc_act01_stage", 1);
            this.ActivateObjectiveStage(1, false);
        }
        if qs.GetFact(n"dc_act01_stage") < 2 {
            qs.SetFact(n"dc_act01_stage", 2);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/01_a1_kabuki_return", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(2, true);
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1120.00, 1736.50, 680.35, 1.00), 0.00, 1, 201);
        return true;
    }

    public final func HandleInteraction(kind: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let player: ref<PlayerPuppet> = GameInstance.GetPlayerSystem(game).GetLocalPlayerMainGameObject() as PlayerPuppet;
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if !IsDefined(player) || !IsDefined(qs) {
            return false;
        }

        // 100 = Archivo 1986-X en Kabuki -> Menú Terminal (Archivo CRT / Entrar o rejugar Acto I)
        if kind == 100 {
            this.m_sys.ShowKabukiTerminalHub(true, qs.GetFact(n"dc_act01_done") > 0 || qs.GetFact(n"dc_act01_stage") >= 2);
            return true;
        }

        // 116..119 = Terminales CRT / Archivos locales dentro del Acto I
        if kind == 116 {
            this.m_sys.OpenCrtArchiveTerminal(5, n"None", n"None", 0.00);
            return true;
        }
        if kind == 117 {
            this.m_sys.OpenCrtArchiveTerminal(7, n"None", n"None", 0.00);
            return true;
        }
        if kind == 118 {
            this.m_sys.OpenCrtArchiveTerminal(9, n"None", n"None", 0.00);
            return true;
        }
        if kind == 119 {
            this.m_sys.OpenCrtArchiveTerminal(10, n"None", n"None", 0.00);
            return true;
        }

        // 110 = Puerta Oeste de Dársena Gris -> Bar «El Faro Roto» (loc = 3)
        if kind == 110 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.TeleportToBrokenBeacon();
            return true;
        }

        // 111 = Salida del Bar «El Faro Roto» -> Regresar al Callejón de Cabinas (loc = 1)
        if kind == 111 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.PrewarmAndTeleport(new Vector4(-1121.80, 1759.00, 680.35, 1.00), -90.00, 1, 0);
            return true;
        }

        // 112 = Puerta Trasera del Bar / Puerta Este del Callejón -> Callejón Trasero de Carga (loc = 4)
        if kind == 112 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.TeleportToBackAlley();
            return true;
        }

        // 113 = Puerta Metálica de Norte -> Clínica Subterránea del Dr. Koga (loc = 5)
        if kind == 113 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.TeleportToNerveClinic();
            return true;
        }

        // 114 = Puerta Trasera del Quirófano -> Sala Privada del Coronel Mercer (loc = 6)
        if kind == 114 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.TeleportToMercerSafehouse();
            return true;
        }

        // 115 = Salida de la Sala Privada de Mercer -> Volver al Quirófano del Dr. Koga (loc = 5)
        if kind == 115 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.TeleportFromMercerToClinic();
            return true;
        }

        // 101 = Descolgar cabina pública en Dársena Gris (Acto I)
        if kind == 101 {
            qs.SetFact(n"dc_a1_phone_greeted", 1);
            if IsDefined(this.m_sys.m_payphones) {
                this.m_sys.m_payphones.StopActiveRing();
            }
            this.m_sys.PlaySfx(n"dc_sfx_handset_pickup");
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_rime_phone_01", n"rime", n"Escarcha", scnDialogLineType.Regular, 18.52));
            this.m_sys.StartSpeechSequence(steps, 201);
            return true;
        }

        // 102 = Hablar con Vasko tras la barra de «El Faro Roto»
        if kind == 102 {
            qs.SetFact(n"dc_a1_vasko_greeted", 1);
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_vasko_greet", n"vasko", n"Vasko", scnDialogLineType.Regular, 25.16));
            this.m_sys.StartSpeechSequence(steps, 215);
            return true;
        }

        // 103 = Hablar con Sable en el reservado norte de «El Faro Roto»
        if kind == 103 {
            qs.SetFact(n"dc_a1_sable_greeted", 1);
            this.m_sys.SitPlayerInSableBooth(this.GetPlayerSableBoothPos(), this.GetPlayerSableBoothYaw());
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_sable_bar_01", n"sable", n"Sable", scnDialogLineType.Regular, 32.04));
            this.m_sys.StartSpeechSequence(steps, 230);
            return true;
        }

        // 104 = Caja de registro eléctrica de cobre en Callejón Trasero
        if kind == 104 {
            this.TriggerRelayCapacitorSurge(player);
            return true;
        }

        // 105 = Cirugía sináptica con Dr. Koga en Clínica Subterránea
        if kind == 105 {
            this.m_sys.SitPlayerInSurgicalChair(this.GetSurgicalChairPos(), this.GetSurgicalChairYaw());
            this.m_sys.PlaySfx(n"dc_sfx_nerve_splice");
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_koga_intro", n"koga", n"Dr. Koga", scnDialogLineType.Regular, 20.18));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_wince", n"player", n"Cero", scnDialogLineType.Regular, 7.38));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_koga_post_op", n"koga", n"Dr. Koga", scnDialogLineType.Regular, 29.09));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_zero_ask_koga_cut", n"player", n"Cero", scnDialogLineType.Regular, 9.71));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_koga_ans_cut", n"koga", n"Dr. Koga", scnDialogLineType.Regular, 13.88));
            this.m_sys.StartSpeechSequence(steps, 240);
            return true;
        }

        // 106 = Contrato en la sala trasera con Coronel Mercer y Sable
        if kind == 106 {
            qs.SetFact(n"dc_a1_mercer_greeted", 1);
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_mercer_offer", n"mercer", n"Coronel Mercer", scnDialogLineType.Regular, 20.92));
            this.m_sys.StartSpeechSequence(steps, 250);
            return true;
        }

        // 107 = Prueba de electrodos reparados en consola de la clínica
        if kind == 107 {
            this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
            qs.SetFact(n"dc_a1_electrode_ok", 1);
            this.m_sys.ShowRelicBanner(n"dc_banner_a1_electrodes", "[ENLACE POR CABLE] Ancho de banda al 100 % — Regresa a Kabuki");
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_rime_electrode_ok", n"rime", n"Escarcha", scnDialogLineType.Regular, 14.52));
            this.m_sys.StartSpeechSequence(steps, 0);
            return true;
        }

        // 108 = Salida Trasera de Mercer (o retorno directo a Kabuki) -> Completar Acto I
        if kind == 108 {
            this.m_sys.ClearAmbientLookAts();
            this.m_sys.PlaySfx(n"dc_sfx_tape_boot");
            if qs.GetFact(n"dc_act01_stage") >= 8 {
                qs.SetFact(n"dc_a1_electrode_ok", 1);
                this.CompleteAct1InKabuki(player);
            } else {
                this.m_sys.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, 0);
            }
            return true;
        }

        return false;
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

    private final func GetLiveNpcPosOrFallback(npcId: EntityID, fallback: Vector4) -> Vector4 {
        if EntityID.IsDefined(npcId) {
            let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
            if IsDefined(des) && des.IsSpawned(npcId) {
                let obj: ref<GameObject> = des.GetEntity(npcId) as GameObject;
                if IsDefined(obj) {
                    return obj.GetWorldPosition();
                }
            }
        }
        return fallback;
    }

    public final func EnsureBarPropsAndActors(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let pPos: Vector4 = player.GetWorldPosition();
        if this.m_sys.ComputeDistanceSq(pPos, this.GetVaskoPos()) > 2025.00 || AbsF(pPos.Z - 53.84) > 8.00 {
            return;
        }
        this.m_sys.ClearConflictingVanillaBarNpcs(player, new Vector4(1636.80, -799.70, 53.81, 1.00), new Vector4(1638.35, -794.15, 54.01, 1.00));
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_barBackDoorId) {
                ses.DespawnTagged(n"DeadChannelBarBackDoor");
                this.m_barBackDoorId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_door_transition_node.ent", this.SnapToGround(new Vector4(1636.95, -792.55, 53.82, 1.00)), -165.20, n"DeadChannelBarBackDoor");
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_sableBoothId) {
                ses.DespawnTagged(n"DeadChannelSableBooth");
                this.m_sableBoothId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_sable_booth_table.ent", this.GetSableBoothPos(), 14.80, n"DeadChannelSableBooth");
            }
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsReady() {
            return;
        }
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_vaskoWsId) {
            this.m_vaskoWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_vasko_bar.ent", this.GetVaskoPos(), this.GetVaskoYaw(), n"DC_WS_Vasko");
        }
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableWsId) {
            this.m_sableWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_sable_booth.ent", this.GetSableBarPos(), this.GetSableBarYaw(), n"DC_WS_Sable");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_vaskoId) {
            this.m_vaskoId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Vasko", this.GetVaskoPos(), this.GetVaskoYaw(), n"DeadChannelVasko", n"default");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_sableBarId) {
            this.m_sableBarId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Sable", this.GetSableBarPos(), this.GetSableBarYaw(), n"DeadChannelSableBar", n"default");
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_vaskoId, this.m_vaskoWsId, n"vasko");
        this.m_sys.EnsureNpcInWorkspot(this.m_sableBarId, this.m_sableWsId, n"sable");
        this.m_sys.RefreshAmbientNpcPresence(this.m_vaskoId, n"vasko", player);
        this.m_sys.RefreshAmbientNpcPresence(this.m_sableBarId, n"sable", player);
    }

    public final func EnsureYardPropsAndActors(player: ref<PlayerPuppet>, stage: Int32, qs: ref<QuestsSystem>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let pPos: Vector4 = player.GetWorldPosition();
        if this.m_sys.ComputeDistanceSq(pPos, this.GetYardAnchorPos()) > 2025.00 || AbsF(pPos.Z - 18.22) > 12.00 {
            return;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_relayBoxId) {
                ses.DespawnTagged(n"DeadChannelAlleyRelayBox");
                this.m_relayBoxId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_alley_hardwire_box.ent", this.SnapToGround(this.GetRelayBoxPos()), -120.00, n"DeadChannelAlleyRelayBox");
            }
            if IsDefined(qs) && qs.GetFact(n"dc_a1_relay_used") == 0 && !this.m_sys.IsStaticPropAliveOrSpawning(this.m_hvCapId) {
                ses.DespawnTagged(n"DeadChannelAlleyHVCap");
                this.m_hvCapId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_alley_hv_capacitor.ent", this.SnapToGround(this.GetHvCapPos()), -30.00, n"DeadChannelAlleyHVCap");
            }
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_clinicKogaSignId) {
                ses.DespawnTagged(n"DeadChannelClinicKogaSign");
                this.m_clinicKogaSignId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_clinic_koga_sign.ent", this.GetClinicKogaSignPos(), -58.86, n"DeadChannelClinicKogaSign");
            }
        }
        if stage > 5 {
            return;
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsReady() {
            return;
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_goroId) && !this.m_ambushReady {
            this.m_goroId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_EnforcerGoro", this.SnapToGround(this.GetGoroPos()), -125.00, n"DeadChannelGoro");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_makoId) && !this.m_ambushReady {
            this.m_makoId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_EnforcerMako", this.SnapToGround(this.GetMakoPos()), -115.00, n"DeadChannelMako");
        }
        if !this.m_ambushReady
            && EntityID.IsDefined(this.m_goroId) && des.IsSpawned(this.m_goroId)
            && EntityID.IsDefined(this.m_makoId) && des.IsSpawned(this.m_makoId) {
            let gNpc: ref<ScriptedPuppet> = des.GetEntity(this.m_goroId) as ScriptedPuppet;
            let mNpc: ref<ScriptedPuppet> = des.GetEntity(this.m_makoId) as ScriptedPuppet;
            if IsDefined(gNpc) && ScriptedPuppet.IsActive(gNpc) && IsDefined(mNpc) && ScriptedPuppet.IsActive(mNpc) {
                this.m_ambushReady = true;
            }
        }
    }

    public final func EnsureClinicPropsAndActors(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let pPos: Vector4 = player.GetWorldPosition();
        if this.m_sys.ComputeDistanceSq(pPos, this.GetKogaPos()) > 2025.00 || AbsF(pPos.Z - 18.35) > 12.00 {
            return;
        }
        this.m_sys.SetClinicVanillaSuppressed(true);
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() {
            ses.DespawnTagged(n"DeadChannelClinicConsole");
            ses.DespawnTagged(n"DeadChannelClinicReturn");
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_clinicMercerDoorId) {
                ses.DespawnTagged(n"DeadChannelClinicMercerDoor");
                this.m_clinicMercerDoorId = this.m_sys.SpawnStaticProp(r"dead_channel\\entities\\dc_door_transition_node.ent", this.GetClinicToMercerDoorPos(), 121.10, n"DeadChannelClinicMercerDoor");
            }
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsReady() {
            return;
        }
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_kogaWsId) {
            this.m_kogaWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_koga_clinic.ent", this.GetKogaPos(), this.GetKogaYaw(), n"DC_WS_Koga");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_kogaId) {
            this.m_kogaId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_DrKoga", this.GetKogaPos(), this.GetKogaYaw(), n"DeadChannelKoga", n"default");
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_kogaId, this.m_kogaWsId, n"koga");
        this.m_sys.RefreshAmbientNpcPresence(this.m_kogaId, n"koga", player);
    }

    public final func EnsureMercerRoomActors(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let pPos: Vector4 = player.GetWorldPosition();
        if this.m_sys.ComputeDistanceSq(pPos, this.GetMercerPos()) > 2025.00 || AbsF(pPos.Z - 49.84) > 12.00 {
            return;
        }
        this.m_sys.SetBrokenBeaconVanillaSuppressed(true);
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) && ses.IsReady() && !this.m_sys.IsStaticPropAliveOrSpawning(this.m_mercerLampId) {
            ses.DespawnTagged(n"DeadChannelMercerLamp");
            this.m_mercerLampId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_mercer_room_lamp.ent",
                new Vector4(1662.20, -788.60, 51.65, 1.00),
                0.00,
                n"DeadChannelMercerLamp"
            );
        }
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if !IsDefined(des) || !des.IsReady() {
            return;
        }
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_mercerWsId) {
            this.m_mercerWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_mercer_idle.ent", this.GetMercerPos(), this.GetMercerYaw(), n"DC_WS_Mercer");
        }
        if !this.m_sys.IsWorkspotAnchorAliveOrSpawning(this.m_sableClinicWsId) {
            this.m_sableClinicWsId = this.m_sys.SpawnWorkspotAnchor(r"dead_channel\\entities\\dc_ws_sable_clinic.ent", this.GetSableClinicPos(), this.GetSableClinicYaw(), n"DC_WS_SableClinic");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_mercerId) {
            this.m_mercerId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Mercer", this.GetMercerPos(), this.GetMercerYaw(), n"DeadChannelMercer", n"default");
        }
        if !this.m_sys.IsDynamicNpcAliveOrSpawning(this.m_sableClinicId) {
            this.m_sableClinicId = this.m_sys.SpawnDynamicNpc(t"Character.DeadChannel_Sable", this.GetSableClinicPos(), this.GetSableClinicYaw(), n"DeadChannelSableClinic", n"default");
        }
        this.m_sys.EnsureNpcInWorkspot(this.m_mercerId, this.m_mercerWsId, n"mercer");
        this.m_sys.EnsureNpcInWorkspot(this.m_sableClinicId, this.m_sableClinicWsId, n"sable_clinic");
        this.m_sys.RefreshAmbientNpcPresence(this.m_mercerId, n"mercer", player);
        this.m_sys.RefreshAmbientNpcPresence(this.m_sableClinicId, n"sable", player);
    }

    private final func SyncDoorMappinToTarget(stage: Int32, objPath: String, loc: Int32) -> Bool {
        if loc == 1 {
            if stage <= 4 {
                let wPos: Vector4 = this.GetAlleyWestDoorPos();
                this.m_sys.UpdateDynamicMappin(100 + stage, objPath, false, new Vector4(wPos.X, wPos.Y, wPos.Z + 1.50, 1.00), n"dc_mappin_a1_west_door", "Puerta Oeste: Bar «El Faro Roto»");
            } else {
                let ePos: Vector4 = this.GetAlleyEastDoorPos();
                this.m_sys.UpdateDynamicMappin(100 + stage, objPath, false, new Vector4(ePos.X, ePos.Y, ePos.Z + 1.50, 1.00), n"dc_mappin_a1_east_door", "Puerta Este: Callejón Trasero");
            }
            return true;
        }
        if loc == 3 && stage >= 5 {
            let bPos: Vector4 = this.GetBarBackDoorPos();
            this.m_sys.UpdateDynamicMappin(100 + stage, objPath, false, new Vector4(bPos.X, bPos.Y, bPos.Z + 1.50, 1.00), n"dc_mappin_a1_back_door", "Puerta Trasera: Callejón de Carga");
            return true;
        }
        if loc == 4 && stage >= 6 {
            let dPos: Vector4 = this.GetClinicOuterDoorPos();
            this.m_sys.UpdateDynamicMappin(100 + stage, objPath, false, new Vector4(dPos.X, dPos.Y, dPos.Z + 1.55, 1.00), n"dc_mappin_a1_clinic_door", "Puerta Metálica: Clínica del Dr. Koga");
            return true;
        }
        if loc == 5 && stage >= 7 {
            let mDoorPos: Vector4 = this.GetClinicToMercerDoorPos();
            this.m_sys.UpdateDynamicMappin(100 + stage, objPath, false, new Vector4(mDoorPos.X, mDoorPos.Y, mDoorPos.Z + 1.55, 1.00), n"dc_mappin_a1_mercer_door", "Puerta Trasera: Sala Privada de Mercer");
            return true;
        }
        if loc == 6 && stage < 7 {
            let exDoorPos: Vector4 = this.GetMercerRoomExitDoorPos();
            this.m_sys.UpdateDynamicMappin(100 + stage, objPath, false, new Vector4(exDoorPos.X, exDoorPos.Y, exDoorPos.Z + 1.55, 1.00), n"dc_mappin_a1_mercer_exit", "Puerta: Volver al Quirófano de Koga");
            return true;
        }
        return false;
    }

    private final func SyncStageMappin(stage: Int32, loc: Int32, qs: ref<QuestsSystem>) -> Void {
        let qPath: String = "quests/side_quest/dead_channel_act1_quest";
        let pPath: String = "quests/side_quest/dead_channel_act1_quest/phase_act1";
        if stage <= 0 || stage >= 9 {
            this.m_sys.SyncObjectivePinLoop(0, qPath, pPath, "", "", this.AllPinPaths());
            this.m_sys.ClearMappin();
            return;
        }
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage, loc, qs);
        this.m_sys.SyncObjectivePinLoop(100 + stage, qPath, pPath, objPath, pinPath, this.AllPinPaths());

        let kabukiPinPos: Vector4 = new Vector4(this.m_kabukiTermPos.X, this.m_kabukiTermPos.Y, this.m_kabukiTermPos.Z + 1.45, 1.00);
        if stage == 1 || loc == 0 {
            this.m_sys.UpdateDynamicMappin(100 + stage, objPath, stage == 1, kabukiPinPos, n"dc_mappin_a1_kabuki", "Archivo 1986-X (Acto I — Dársena Gris)");
            return;
        }
        if stage == 2 {
            let rPos: Vector4 = IsDefined(this.m_sys.m_payphones) ? this.m_sys.m_payphones.GetActiveRingingPos() : new Vector4(-1116.40, 1744.00, 680.00, 1.00);
            this.m_sys.UpdateDynamicMappin(102, objPath, false, new Vector4(rPos.X, rPos.Y, rPos.Z + 1.55, 1.00), n"dc_mappin_a1_phone", "Dársena Gris: Cabina Telefónica");
            return;
        }
        if stage == 3 {
            if !this.SyncDoorMappinToTarget(stage, objPath, loc) {
                let vPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_vaskoId, this.GetVaskoPos());
                this.m_sys.UpdateDynamicMappin(103, objPath, false, new Vector4(vPos.X, vPos.Y, vPos.Z + 1.85, 1.00), n"dc_mappin_a1_vasko", "Bar «El Faro Roto»: Vasko");
            }
            return;
        }
        if stage == 4 {
            if !this.SyncDoorMappinToTarget(stage, objPath, loc) {
                let sPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_sableBarId, this.GetSableBarPos());
                this.m_sys.UpdateDynamicMappin(104, objPath, false, new Vector4(sPos.X, sPos.Y, sPos.Z + 1.45, 1.00), n"dc_mappin_a1_sable", "Bar «El Faro Roto»: Sable");
            }
            return;
        }
        if stage == 5 {
            if !this.SyncDoorMappinToTarget(stage, objPath, loc) {
                let yPos: Vector4 = this.GetRelayBoxPos();
                if IsDefined(qs) && (qs.GetFact(n"dc_a1_relay_used") > 0 || this.m_ambushEngaged) {
                    let combatElapsedPin: Float = this.m_ambushEngaged ? 0.50 : 0.00;
                    if EntityID.IsDefined(this.m_goroId) && !this.m_sys.IsNpcNeutralized(this.m_goroId, this.GetYardAnchorPos(), combatElapsedPin) {
                        yPos = this.GetLiveNpcPosOrFallback(this.m_goroId, this.GetGoroPos());
                    } else if EntityID.IsDefined(this.m_makoId) && !this.m_sys.IsNpcNeutralized(this.m_makoId, this.GetYardAnchorPos(), combatElapsedPin) {
                        yPos = this.GetLiveNpcPosOrFallback(this.m_makoId, this.GetMakoPos());
                    } else {
                        yPos = this.GetYardAnchorPos();
                    }
                }
                this.m_sys.UpdateDynamicMappin(105, objPath, false, new Vector4(yPos.X, yPos.Y, yPos.Z + 1.75, 1.00), n"dc_mappin_a1_yard", "Callejón Trasero: Relé / Emboscada");
            }
            return;
        }
        if stage == 6 {
            if !this.SyncDoorMappinToTarget(stage, objPath, loc) {
                let kPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_kogaId, this.GetKogaPos());
                this.m_sys.UpdateDynamicMappin(106, objPath, false, new Vector4(kPos.X, kPos.Y, kPos.Z + 1.85, 1.00), n"dc_mappin_a1_koga", "Clínica Nerviosa: Dr. Koga");
            }
            return;
        }
        if stage == 7 {
            if !this.SyncDoorMappinToTarget(stage, objPath, loc) {
                let mPos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_mercerId, this.GetMercerPos());
                this.m_sys.UpdateDynamicMappin(107, objPath, false, new Vector4(mPos.X, mPos.Y, mPos.Z + 1.85, 1.00), n"dc_mappin_a1_mercer", "Clínica: Coronel Mercer");
            }
            return;
        }
        if stage == 8 {
            if loc == 6 {
                let backExPos: Vector4 = this.GetMercerRoomBackExitPos();
                this.m_sys.UpdateDynamicMappin(109, objPath, false, new Vector4(backExPos.X, backExPos.Y, backExPos.Z + 1.50, 1.00), n"dc_mappin_a1_mercer_back_exit", "Salida Trasera: Regresar a Kabuki");
            } else if loc == 1 && IsDefined(this.m_sys.m_hardwire) {
                let retSouth: Vector4 = this.m_sys.m_hardwire.GetReturnAnchorPos();
                this.m_sys.UpdateDynamicMappin(109, objPath, false, new Vector4(retSouth.X, retSouth.Y, retSouth.Z + 1.60, 1.00), n"dc_mappin_a1_return", "Terminal de Retorno 1986-X (Kabuki)");
            } else if !this.SyncDoorMappinToTarget(stage, objPath, loc) {
                let backExFallback: Vector4 = this.GetMercerRoomBackExitPos();
                this.m_sys.UpdateDynamicMappin(109, objPath, false, new Vector4(backExFallback.X, backExFallback.Y, backExFallback.Z + 1.50, 1.00), n"dc_mappin_a1_mercer_back_exit", "Salida Trasera: Regresar a Kabuki");
            }
            return;
        }
    }

    public final func Tick(player: ref<PlayerPuppet>, phoneOpen: Bool, fullGameplay: Bool) -> Float {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return 1.00;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);
        if !IsDefined(qs) {
            return 1.00;
        }

        let stage: Int32 = qs.GetFact(n"dc_act01_stage");
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let pPos: Vector4 = player.GetWorldPosition();

        // Migración automática e indolora de partidas guardadas de v0.2.0 a v0.3.0
        if fullGameplay && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v030_migrated") == 0 {
            qs.SetFact(n"dc_v030_migrated", 1);
            if qs.GetFact(n"dc_act01_done") > 0 {
                qs.SetFact(n"dc_act01_rewarded", 1);
                this.m_sys.ShowRelicBanner(n"dc_banner_v030_ready", "[CANAL MUERTO v0.3.0] Pista remasterizada del Acto I lista en el Archivo 1986-X");
            } else if loc == 1 && (stage >= 3 || pPos.X < -1125.00 || pPos.X > -1115.00) {
                this.CleanupEntities();
                if stage == 3 || stage == 4 {
                    this.m_sys.TeleportToBrokenBeacon();
                    return 0.45;
                } else if stage == 5 {
                    this.m_sys.TeleportToBackAlley();
                    return 0.45;
                } else if stage >= 6 {
                    this.m_sys.TeleportToNerveClinic();
                    return 0.45;
                } else {
                    this.m_sys.PrewarmAndTeleport(new Vector4(-1120.00, 1736.50, 680.35, 1.00), 0.00, 1, 201);
                    return 0.45;
                }
            }
        }

        // Migración automática de partidas guardadas de v0.3.0 a v0.3.1 (bar cerrado real + clínica despejada)
        if fullGameplay && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v031_migrated") == 0 {
            qs.SetFact(n"dc_v031_migrated", 1);
            if qs.GetFact(n"dc_act01_done") == 0 {
                if loc == 3 {
                    this.CleanupEntities();
                    this.m_sys.TeleportToBrokenBeacon();
                    return 0.45;
                } else if loc == 5 {
                    this.CleanupEntities();
                    this.m_sys.TeleportToNerveClinic();
                    return 0.45;
                }
            }
        }

        // Migración automática de partidas guardadas de v0.3.1 a v0.3.2 (reservado de Sable + limpieza de pin)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v032_migrated") == 0 {
            qs.SetFact(n"dc_v032_migrated", 1);
            if qs.GetFact(n"dc_act01_done") == 0 && loc == 3 {
                this.CleanupEntities();
                this.m_sys.ClearMappin();
            }
        }

        // Migración automática de partidas guardadas de v0.3.2 a v0.3.3 (Vasko orientado hacia fuera + Sable dentro del reservado norte real)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v033_migrated") == 0 {
            qs.SetFact(n"dc_v033_migrated", 1);
            if qs.GetFact(n"dc_act01_done") == 0 && loc == 3 {
                this.CleanupEntities();
                this.m_sys.ClearMappin();
            }
        }

        // Migración automática de partidas guardadas de v0.3.3 a v0.3.4 (consola de retorno visible + refresco de pines)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v034_migrated") == 0 {
            qs.SetFact(n"dc_v034_migrated", 1);
            if qs.GetFact(n"dc_act01_done") == 0 && loc > 0 {
                let ses34: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
                if IsDefined(ses34) {
                    ses34.DespawnTagged(n"DeadChannelClinicReturn");
                    ses34.DespawnTagged(n"DeadChannelReturnAnchor");
                }
                this.m_clinicReturnId = new EntityID();
                this.m_sys.ClearMappin();
            }
        }

        // Migración automática de partidas guardadas de v0.3.4 a v0.3.5 (pines cocinados + consola clínica renovada)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v035_migrated") == 0 {
            qs.SetFact(n"dc_v035_migrated", 1);
            let ses35: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
            if IsDefined(ses35) {
                ses35.DespawnTagged(n"DeadChannelClinicReturn");
                ses35.DespawnTagged(n"DeadChannelReturnAnchor");
            }
            this.m_clinicReturnId = new EntityID();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.6 (NPCs con .app/.ent propios + workspots reales)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v036_migrated") == 0 {
            qs.SetFact(n"dc_v036_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.7 (Koga frontal a silla continua, despeje de bar y Sable en clínica)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v037_migrated") == 0 {
            qs.SetFact(n"dc_v037_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.9 (comunidad vanilla desactivada vía WorldStateSystem, Vasko vaso+paño y pin único limpio)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v039_migrated") == 0 {
            qs.SetFact(n"dc_v039_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.10 (Sable postura recostada sin brazos flotantes, Dr. Koga dentro del quirófano y supresión de Cassius Ryder)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v0310_migrated") == 0 {
            qs.SetFact(n"dc_v0310_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.11 (Vasko lejos de escena de bebida, V sentado frente a Sable, Koga sin brazo en pared y Sala privada de Mercer)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v0311_migrated") == 0 {
            qs.SetFact(n"dc_v0311_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.13 (Workspots NPC en bucle, Goro despejado, rótulo DOC KOGA, silla azul + Koga frontal y salida directa desde Mercer)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v0313_migrated") == 0 {
            qs.SetFact(n"dc_v0313_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.3.14 (Rótulo DOC KOGA orientado +Y cubriendo RYDER completo y Dr. Koga despejado fuera del estrecho del sillón)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v0314_migrated") == 0 {
            qs.SetFact(n"dc_v0314_migrated", 1);
            this.CleanupEntities();
            this.m_sys.ForceRefreshQuestPin();
        }

        // Migración automática a v0.4.0 (Archivo CRT 1984 + sincronización de expedientes desbloqueados en Diario > Pinchos)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v040_migrated") == 0 {
            qs.SetFact(n"dc_v040_migrated", 1);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
        }

        // Migración automática a v0.5.1 (puerta clínica-Mercer enrasada + refresco de marcadores en escena)
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v051_migrated") == 0 {
            qs.SetFact(n"dc_v051_migrated", 1);
            let ses51: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
            if IsDefined(ses51) {
                ses51.DespawnTagged(n"DeadChannelClinicMercerDoor");
            }
            this.m_clinicMercerDoorId = new EntityID();
            this.m_sys.ForceRefreshQuestPin();
        }

        if loc == 0 && this.m_sys.IsDialogActiveForOwner(n"dc_kabuki_terminal") && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) > 36.00 {
            this.m_sys.HideDialogChoices();
        }

        if qs.GetFact(n"dc_act01_done") > 0 {
            this.SyncStageMappin(9, loc, qs);
            if loc == 0 {
                this.EnsureKabukiBridgeSpawned(player);
                if !phoneOpen && !this.m_sys.IsUiBlockingWorldInput() && !this.m_sys.IsDialogActive() && !this.m_sys.IsSpeechBlockingWorldInteraction()
                    && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                    this.m_sys.ShowWorldInteraction(100, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                    return 0.16;
                }
            }
            this.m_sys.HideWorldInteraction();
            return loc == 0 ? 0.25 : 1.00;
        }

        if stage == 0 {
            if !fullGameplay || this.m_sys.m_sessionReadyTicks < 4 || !this.m_sys.HasReachedNightCityAct1(player) {
                return 0.70;
            }
            qs.SetFact(n"dc_act01_stage", 1);
            this.ActivateObjectiveStage(1, true);
            this.m_sys.ShowRelicBanner(n"dc_banner_a1_start", "[CANAL MUERTO — ACTO I] Enlace de Dársena Gris abierto en el Archivo 1986-X");
            return 0.45;
        }

        // Cruce físico directo entre el Callejón Trasero (loc=4) y la Clínica del Dr. Koga (loc=5) por single_door real
        if loc == 4 && stage >= 6 && pPos.X <= -1682.80 && pPos.Y >= 2384.50 && pPos.Y <= 2388.50 && AbsF(pPos.Z - 18.35) <= 2.50 {
            if IsDefined(this.m_sys.m_worldLock) {
                this.m_sys.m_worldLock.SetOffGridState(player, true, 5);
            }
            loc = 5;
            this.OnPostTeleport(205);
        } else if loc == 5 && pPos.X >= -1681.00 && pPos.Y >= 2385.00 && AbsF(pPos.Z - 18.25) <= 2.50 {
            if IsDefined(this.m_sys.m_worldLock) {
                this.m_sys.m_worldLock.SetOffGridState(player, true, 4);
            }
            loc = 4;
        }

        if loc == 0 {
            this.EnsureKabukiBridgeSpawned(player);
        } else if loc == 1 {
            this.m_sys.EnsureAlleyShellSpawned();
            if IsDefined(this.m_sys.m_hardwire) {
                this.m_sys.m_hardwire.EnsureGreyDockPropsSpawned();
            }
        } else if loc == 2 {
            this.m_sys.EnsureGridShellSpawned();
            if IsDefined(this.m_sys.m_hardwire) {
                this.m_sys.m_hardwire.EnsureGridPropsSpawned();
            }
        } else if loc == 3 {
            this.EnsureBarPropsAndActors(player);
        } else if loc == 4 {
            this.EnsureYardPropsAndActors(player, stage, qs);
            if stage >= 6 {
                this.EnsureClinicPropsAndActors(player);
            }
        } else if loc == 5 {
            this.EnsureClinicPropsAndActors(player);
        } else if loc == 6 {
            this.EnsureMercerRoomActors(player);
        }

        let ringBoothIdx: Int32 = -1;
        if loc == 1 && IsDefined(this.m_sys.m_payphones) {
            ringBoothIdx = this.m_sys.m_payphones.Tick(player, stage == 2, this.m_sys.m_isPlayingDialogueSequence, this.m_sys.IsDialogActive());
        }
        this.SyncStageMappin(stage, loc, qs);

        // Aserción continua de hubs de diálogo pendientes tras saludo presencial
        if !phoneOpen && !this.m_sys.IsUiBlockingWorldInput() && !this.m_sys.m_isPlayingDialogueSequence {
            if loc == 1 && stage == 2 && qs.GetFact(n"dc_a1_phone_greeted") > 0 && IsDefined(this.m_sys.m_payphones) {
                let phoneDistSq: Float = this.m_sys.ComputeDistanceSq(pPos, this.m_sys.m_payphones.GetActiveRingingPos());
                if phoneDistSq <= 42.25 {
                    this.m_sys.HideWorldInteraction();
                    if !this.m_sys.IsDialogActiveForOwner(n"dc_act01_payphone") {
                        this.ShowPayphoneDialogHub();
                    }
                    return 0.18;
                } else if phoneDistSq > 56.25 && this.m_sys.IsDialogActive() {
                    this.m_sys.HideDialogChoices();
                }
            } else if loc == 3 && stage == 3 && qs.GetFact(n"dc_a1_vasko_greeted") > 0 {
                let vaskoDistSq: Float = this.m_sys.ComputeDistanceSq(pPos, this.GetLiveNpcPosOrFallback(this.m_vaskoId, this.GetVaskoPos()));
                if vaskoDistSq <= 36.00 {
                    this.m_sys.HideWorldInteraction();
                    if !this.m_sys.IsDialogActiveForOwner(n"dc_act01_vasko") {
                        this.ShowVaskoDialogHub();
                    }
                    return 0.18;
                } else if vaskoDistSq > 49.00 && this.m_sys.IsDialogActive() {
                    this.m_sys.HideDialogChoices();
                }
            } else if loc == 3 && stage == 4 && qs.GetFact(n"dc_a1_sable_greeted") > 0 {
                let sableDistSq: Float = this.m_sys.ComputeDistanceSq(pPos, this.GetLiveNpcPosOrFallback(this.m_sableBarId, this.GetSableBarPos()));
                if sableDistSq <= 36.00 {
                    this.m_sys.HideWorldInteraction();
                    if !this.m_sys.IsDialogActiveForOwner(n"dc_act01_sable_bar") {
                        this.ShowSableBarDialogHub();
                    }
                    return 0.18;
                } else if sableDistSq > 49.00 && this.m_sys.IsDialogActive() {
                    this.m_sys.HideDialogChoices();
                }
            } else if loc == 6 && stage == 7 && qs.GetFact(n"dc_a1_mercer_greeted") > 0 {
                let mercerDistSq: Float = this.m_sys.ComputeDistanceSq(pPos, this.GetLiveNpcPosOrFallback(this.m_mercerId, this.GetMercerPos()));
                if mercerDistSq <= 36.00 {
                    this.m_sys.HideWorldInteraction();
                    if !this.m_sys.IsDialogActiveForOwner(n"dc_act01_mercer") {
                        this.ShowMercerDialogHub();
                    }
                    return 0.18;
                } else if mercerDistSq > 49.00 && this.m_sys.IsDialogActive() {
                    this.m_sys.HideDialogChoices();
                }
            }
        }

        // Lógica de emboscada / combate en el Callejón Trasero de Carga (loc == 4, stage == 5)
        if loc == 4 && stage == 5 && (this.m_ambushReady || this.m_ambushEngaged || (EntityID.IsDefined(this.m_goroId) && GameInstance.GetDynamicEntitySystem().IsSpawned(this.m_goroId))) {
            let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
            let poolSys: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(game);
            if !this.m_ambushEngaged {
                let aggroDamaged: Bool = false;
                if IsDefined(des) && IsDefined(poolSys) {
                    if EntityID.IsDefined(this.m_goroId) && des.IsSpawned(this.m_goroId) && poolSys.GetStatPoolValue(Cast<StatsObjectID>(this.m_goroId), gamedataStatPoolType.Health, true) < 99.00 {
                        aggroDamaged = true;
                    }
                    if EntityID.IsDefined(this.m_makoId) && des.IsSpawned(this.m_makoId) && poolSys.GetStatPoolValue(Cast<StatsObjectID>(this.m_makoId), gamedataStatPoolType.Health, true) < 99.00 {
                        aggroDamaged = true;
                    }
                }
                if aggroDamaged || (this.m_sys.ComputeDistanceSq(pPos, this.GetYardAnchorPos()) <= 42.25 && AbsF(pPos.Z - 18.22) <= 3.00 && (pPos.X <= -1674.80 || qs.GetFact(n"dc_a1_relay_used") > 0)) {
                    this.EngageAmbushCombat(player);
                }
            } else {
                let nowSim: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
                let combatElapsed: Float = MaxF(0.00, nowSim - this.m_ambushStartedAt);
                if combatElapsed >= 0.40
                    && this.m_sys.IsNpcNeutralized(this.m_goroId, this.GetYardAnchorPos(), combatElapsed)
                    && this.m_sys.IsNpcNeutralized(this.m_makoId, this.GetYardAnchorPos(), combatElapsed) {
                    qs.SetFact(n"dc_act01_stage", 6);
                    this.EnsureClinicPropsAndActors(player);
                    if IsDefined(jm) {
                        jm.ChangeEntryState("quests/side_quest/dead_channel_act1_quest/phase_act1/05_a1_back_alley", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                    }
                    this.ActivateObjectiveStage(6, true);
                    this.m_sys.SyncUnlockedArchiveJournalEntries();
                    this.m_sys.ShowRelicBanner(n"dc_banner_a1_yard_clear", "[DÁRSENA GRIS] Callejón trasero despejado — Clínica Nerviosa abierta al fondo");
                    let steps: array<ref<DeadChannelSpeechStep>>;
                    ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_a1_sable_alley_clear", n"sable_call", n"Sable", scnDialogLineType.Regular, 14.18));
                    this.m_sys.StartSpeechSequence(steps, 0);
                    return 0.25;
                }
            }
        }

        if phoneOpen || this.m_sys.IsUiBlockingWorldInput() || this.m_sys.IsDialogActive() || this.m_sys.IsSpeechBlockingWorldInteraction() || this.m_sys.IsInteractionGuardActive() {
            this.m_sys.HideWorldInteraction();
            return 0.15;
        }

        let wantInteraction: Bool = false;
        if loc == 0 {
            if this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(100, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                wantInteraction = true;
            }
        } else if loc == 1 {
            if stage == 2 && ringBoothIdx >= 0 && qs.GetFact(n"dc_a1_phone_greeted") == 0 {
                this.m_sys.ShowWorldInteraction(101, n"dc_hub_payphone_title", "Cabina Telefónica Pública", n"dc_act_payphone_pickup", "Descolgar auricular", true);
                wantInteraction = true;
            } else if stage >= 3 && this.m_sys.ComputeDistanceSq(pPos, this.GetAlleyWestDoorPos()) <= 4.84 && AbsF(pPos.Z - 680.00) <= 2.40 {
                this.m_sys.ShowWorldInteraction(110, n"dc_hub_bar_door_title", "Bar «El Faro Roto»", n"dc_act_bar_enter", "Entrar en El Faro Roto", false);
                wantInteraction = true;
            } else if stage >= 5 && this.m_sys.ComputeDistanceSq(pPos, this.GetAlleyEastDoorPos()) <= 4.84 && AbsF(pPos.Z - 680.00) <= 2.40 {
                this.m_sys.ShowWorldInteraction(112, n"dc_hub_yard_door_title", "Acceso al Callejón Trasero", n"dc_act_yard_enter", "Salir al Callejón Trasero de Carga", false);
                wantInteraction = true;
            } else if stage >= 8 && qs.GetFact(n"dc_a1_electrode_ok") > 0 && IsDefined(this.m_sys.m_hardwire) {
                let retSouth: Vector4 = this.m_sys.m_hardwire.GetReturnAnchorPos();
                if this.m_sys.ComputeDistanceSq(pPos, retSouth) <= 5.76 && AbsF(pPos.Z - retSouth.Z) <= 2.40 {
                    this.m_sys.ShowWorldInteraction(108, n"dc_hub_return_title", "Terminal de Retorno 1986-X", n"dc_act_return_kabuki", "Desconectar y regresar a Kabuki", false);
                    wantInteraction = true;
                }
            }
            if !wantInteraction && IsDefined(this.m_sys.m_hardwire) {
                let crtA1Pos: Vector4 = this.m_sys.m_hardwire.GetCrtPos();
                if this.m_sys.ComputeDistanceSq(pPos, crtA1Pos) <= 4.00 && AbsF(pPos.Z - crtA1Pos.Z) <= 2.40 {
                    this.m_sys.ShowWorldInteraction(116, n"dc_hub_crt_title", "Monitor CRT — Archivo 1984", n"dc_crt_prompt_read", "Consultar Archivo CRT 1984", false);
                    wantInteraction = true;
                }
            }
        } else if loc == 3 {
            let vaskoLivePos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_vaskoId, this.GetVaskoPos());
            let sableLivePos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_sableBarId, this.GetSableBarPos());
            if stage == 3 && this.m_sys.ComputeDistanceSq(pPos, vaskoLivePos) <= 9.00 && AbsF(pPos.Z - 53.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(102, n"dc_hub_vasko_title", "Vasko — Bar «El Faro Roto»", n"dc_act_vasko_talk", "Hablar con Vasko sobre Dársena Gris", true);
                wantInteraction = true;
            } else if stage == 4 && qs.GetFact(n"dc_a1_sable_greeted") == 0 && this.m_sys.ComputeDistanceSq(pPos, sableLivePos) <= 14.44 && AbsF(pPos.Z - 53.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(103, n"dc_hub_sable_title", "Sable — Mercenaria Espejada", n"dc_act_sable_sit_talk", "Sentarse y hablar con Sable", true);
                wantInteraction = true;
            } else if stage >= 5 && this.m_sys.ComputeDistanceSq(pPos, this.GetBarBackDoorPos()) <= 4.84 && AbsF(pPos.Z - 53.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(112, n"dc_hub_yard_door_title", "Acceso al Callejón Trasero", n"dc_act_yard_enter", "Salir al Callejón Trasero de Carga", false);
                wantInteraction = true;
            } else if this.m_sys.ComputeDistanceSq(pPos, this.GetBarFrontDoorPos()) <= 4.84 && AbsF(pPos.Z - 53.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(111, n"dc_hub_alley_return_title", "Salida a Dársena Gris", n"dc_act_alley_return", "Volver al callejón de cabinas", false);
                wantInteraction = true;
            } else if stage >= 5 && this.m_sys.ComputeDistanceSq(pPos, sableLivePos) <= 9.00 && AbsF(pPos.Z - 53.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(117, n"dc_hub_sable_title", "Dossier — Mesa de Sable", n"dc_crt_prompt_read", "Consultar Archivo CRT 1984", false);
                wantInteraction = true;
            }
        } else if loc == 4 {
            if stage == 5 && qs.GetFact(n"dc_a1_relay_used") == 0 && this.m_sys.ComputeDistanceSq(pPos, this.GetRelayBoxPos()) <= 5.76 && AbsF(pPos.Z - 18.22) <= 2.40 {
                this.m_sys.ShowWorldInteraction(104, n"dc_hub_relay_title", "Caja de Registro de Cobre", n"dc_act_relay_surge", "Conectar llave y sobrecargar condensador", false);
                wantInteraction = true;
            } else if stage >= 6 && this.m_sys.ComputeDistanceSq(pPos, this.GetClinicOuterDoorPos()) <= 4.84 && AbsF(pPos.Z - 18.22) <= 2.40 {
                this.m_sys.ShowWorldInteraction(113, n"dc_hub_clinic_door_title", "Clínica del Dr. Koga", n"dc_act_clinic_enter", "Entrar al quirófano subterráneo", false);
                wantInteraction = true;
            }
        } else if loc == 5 {
            let kogaLivePos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_kogaId, this.GetKogaPos());
            if stage == 6 && this.m_sys.ComputeDistanceSq(pPos, kogaLivePos) <= 10.89 && AbsF(pPos.Z - 18.35) <= 2.40 {
                this.m_sys.ShowWorldInteraction(105, n"dc_hub_koga_title", "Dr. Koga — Quirófano Clandestino", n"dc_act_koga_op", "Someterse a reconstrucción sináptica", true);
                wantInteraction = true;
            } else if stage >= 7 && this.m_sys.ComputeDistanceSq(pPos, this.GetClinicToMercerTriggerPos()) <= 2.56 && AbsF(pPos.Z - 18.35) <= 2.20 {
                this.m_sys.ShowWorldInteraction(114, n"dc_hub_mercer_door_title", "Sala Trasera — Coronel Mercer", n"dc_act_mercer_door_enter", "Entrar a la sala privada de Mercer", false);
                wantInteraction = true;
            } else if stage >= 7 && this.m_sys.ComputeDistanceSq(pPos, this.GetSurgicalChairPos()) <= 3.24 && AbsF(pPos.Z - 18.35) <= 2.40 {
                this.m_sys.ShowWorldInteraction(118, n"dc_hub_koga_title", "Informe Médico — Dr. Koga", n"dc_crt_prompt_read", "Consultar Archivo CRT 1984", false);
                wantInteraction = true;
            }
        } else if loc == 6 {
            let mercerLivePos: Vector4 = this.GetLiveNpcPosOrFallback(this.m_mercerId, this.GetMercerPos());
            if stage == 7 && qs.GetFact(n"dc_a1_mercer_greeted") == 0 && this.m_sys.ComputeDistanceSq(pPos, mercerLivePos) <= 5.76 && AbsF(pPos.Z - 49.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(106, n"dc_hub_mercer_title", "Coronel Mercer y Sable", n"dc_act_mercer_talk", "Negociar contrato de Sensora", true);
                wantInteraction = true;
            } else if stage >= 8 && this.m_sys.ComputeDistanceSq(pPos, this.GetMercerRoomBackExitPos()) <= 4.84 && AbsF(pPos.Z - 49.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(108, n"dc_hub_mercer_back_exit_title", "Salida Trasera — Fin del Acto I", n"dc_act_mercer_back_exit", "Verificar electrodos y regresar a Kabuki", false);
                wantInteraction = true;
            } else if stage <= 7 && this.m_sys.ComputeDistanceSq(pPos, this.GetMercerRoomExitDoorPos()) <= 4.00 && AbsF(pPos.Z - 49.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(115, n"dc_hub_mercer_exit_title", "Salida al Quirófano", n"dc_act_mercer_exit", "Volver al quirófano del Dr. Koga", false);
                wantInteraction = true;
            } else if stage >= 8 && this.m_sys.ComputeDistanceSq(pPos, mercerLivePos) <= 7.84 && AbsF(pPos.Z - 49.84) <= 2.40 {
                this.m_sys.ShowWorldInteraction(119, n"dc_hub_mercer_title", "Dossier Sensora — Sala Mercer", n"dc_crt_prompt_read", "Consultar Archivo CRT 1984", false);
                wantInteraction = true;
            }
        }

        if !wantInteraction {
            this.m_sys.HideWorldInteraction();
        }
        return loc > 0 ? 0.14 : 0.25;
    }
}
