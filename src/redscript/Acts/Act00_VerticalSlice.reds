// Canal Muerto / Dead Channel — Fase 0: Vertical Slice (El Callejón y la Cabina)
module DeadChannel

public class DeadChannelAct00Handler {
    private let m_sys: wref<DeadChannelSystem>;
    private let m_kabukiTermId: EntityID;
    private let m_kabukiTermPos: Vector4;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.ResetRuntimeFlags();
    }

    public final func ResetRuntimeFlags() -> Void {
        this.m_kabukiTermId = new EntityID();
        this.m_kabukiTermPos = this.GetKabukiBridgeBasePos();
    }

    public final func GetKabukiBridgeBasePos() -> Vector4 = new Vector4(-1148.55, 1659.40, 22.80, 1.00);

    private final func AllPinPaths() -> array<String> {
        return [
            "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge/mp_p0_kabuki"
        ];
    }

    private final func ResolveStageObjAndDesc(stage: Int32, out objPath: String, out descPath: String) -> Void {
        if stage == 1 {
            objPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge";
            descPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge/desc_p0_01";
        } else if stage == 2 {
            objPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/02_p0_grey_dock_phone";
            descPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/02_p0_grey_dock_phone/desc_p0_02";
        } else if stage == 3 {
            objPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/03_p0_ataud44_crt";
            descPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/03_p0_ataud44_crt/desc_p0_03";
        } else if stage == 4 {
            objPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/04_p0_hardwire_jack";
            descPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/04_p0_hardwire_jack/desc_p0_04";
        } else if stage == 5 {
            objPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/05_p0_grid_calibrate";
            descPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/05_p0_grid_calibrate/desc_p0_05";
        } else if stage == 6 {
            objPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/06_p0_return_kabuki";
            descPath = "quests/side_quest/dead_channel_p0_quest/phase_p0/06_p0_return_kabuki/desc_p0_06";
        } else {
            objPath = "";
            descPath = "";
        }
    }

    private final func ResolveStagePinPath(stage: Int32, loc: Int32) -> String {
        if stage == 1 {
            return "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge/mp_p0_kabuki";
        }
        return "";
    }

    public final func CleanupEntities() -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelKabukiBridge");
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
                "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge/desc_p0_01",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/02_p0_grey_dock_phone/desc_p0_02",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/03_p0_ataud44_crt/desc_p0_03",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/04_p0_hardwire_jack/desc_p0_04",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/05_p0_grid_calibrate/desc_p0_05",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/06_p0_return_kabuki/desc_p0_06",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/desc_p0_done"
            ];
            for dp in descPaths {
                jm.ChangeEntryState(dp, "gameJournalQuestDescription", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            let objPaths: array<String> = [
                "quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/02_p0_grey_dock_phone",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/03_p0_ataud44_crt",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/04_p0_hardwire_jack",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/05_p0_grid_calibrate",
                "quests/side_quest/dead_channel_p0_quest/phase_p0/06_p0_return_kabuki"
            ];
            for op in objPaths {
                jm.ChangeEntryState(op, "gameJournalQuestObjective", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            }
            jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0", "gameJournalQuestPhase", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest", "gameJournalQuest", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("onscreens/dead_channel_shards/dc_shard_p0_ataud44", "gameJournalOnscreen", gameJournalEntryState.Inactive, JournalNotifyOption.DoNotNotify);
        }

        if IsDefined(qs) {
            qs.SetFact(n"dc_in_world", 0);
            qs.SetFact(n"dc_location", 0);
            qs.SetFact(n"dc_act00_stage", 0);
            qs.SetFact(n"dc_p0_done", 0);
            qs.SetFact(n"dc_wake_played", 0);
            qs.SetFact(n"dc_narr_bridge_played", 0);
            qs.SetFact(n"dc_asked_who", 0);
            qs.SetFact(n"dc_asked_toxin", 0);
            qs.SetFact(n"dc_asked_pod", 0);
            qs.SetFact(n"dc_p0_phone_greeted", 0);
            qs.SetFact(n"dc_hardwired_active", 0);
            qs.SetFact(n"dc_rom_inserted", 0);
            qs.SetFact(n"dc_p0_crt_read", 0);
            qs.SetFact(n"dc_p0_narr_coffin44", 0);
            qs.SetFact(n"dc_p0_narr_grid_after", 0);
            qs.SetFact(n"dc_p0_outro_played", 0);
        }
    }

    public final func ActivateObjectiveStage(stage: Int32, notify: Bool) -> Void {
        if !IsDefined(this.m_sys) || stage < 1 || stage > 6 {
            return;
        }
        let questPath: String = "quests/side_quest/dead_channel_p0_quest";
        let phasePath: String = "quests/side_quest/dead_channel_p0_quest/phase_p0";
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        let pinPath: String = this.ResolveStagePinPath(stage, loc);
        this.m_sys.ActivateObjectiveWithPin(stage, questPath, phasePath, objPath, pinPath, descPath, this.AllPinPaths(), notify);
    }

    public final func ShowPayphoneDialogHub() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        if !IsDefined(qs) || qs.GetFact(n"dc_act00_stage") != 2 {
            return;
        }
        let choices: array<ListChoiceData>;
        let optIds: array<Int32>;
        if qs.GetFact(n"dc_asked_who") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_p0_who", "¿Cómo haces sonar las cabinas públicas una detrás de otra?"), false, false));
            ArrayPush(optIds, 1);
        }
        if qs.GetFact(n"dc_asked_toxin") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_p0_toxin", "Todavía me arden los nervios... ¿aguantaré una proyección por cable?"), false, false));
            ArrayPush(optIds, 2);
        }
        if qs.GetFact(n"dc_asked_pod") == 0 {
            ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_p0_pod", "¿Qué pinto yo volviendo al Ataúd 44 con catorce días de deuda?"), false, false));
            ArrayPush(optIds, 4);
        }
        ArrayPush(choices, this.m_sys.MakeDialogChoice(this.m_sys.GetLoc(n"dc_choice_p0_accept", "Entendido. Voy al Ataúd 44 a recoger el pase y conectar la consola."), true, false));
        ArrayPush(optIds, 3);
        this.m_sys.PushDialogHub(n"dc_act00_payphone", this.m_sys.GetLoc(n"dc_speaker_rime", "Escarcha"), choices, optIds);
    }

    public final func HandleDialogOption(optionId: Int32) -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        let steps: array<ref<DeadChannelSpeechStep>>;
        if optionId == 1 {
            qs.SetFact(n"dc_asked_who", 1);
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_zero_ask_who", n"player", n"Cero", scnDialogLineType.Regular, 6.56));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_rime_ans_who", n"rime", n"Escarcha", scnDialogLineType.Regular, 16.04));
            this.m_sys.StartSpeechSequence(steps, 111);
            return true;
        }
        if optionId == 2 {
            qs.SetFact(n"dc_asked_toxin", 1);
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_zero_ask_toxin", n"player", n"Cero", scnDialogLineType.Regular, 10.26));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_rime_ans_toxin", n"rime", n"Escarcha", scnDialogLineType.Regular, 26.40));
            this.m_sys.StartSpeechSequence(steps, 112);
            return true;
        }
        if optionId == 4 {
            qs.SetFact(n"dc_asked_pod", 1);
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_zero_ask_pod", n"player", n"Cero", scnDialogLineType.Regular, 9.71));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_rime_ans_pod", n"rime", n"Escarcha", scnDialogLineType.Regular, 17.84));
            this.m_sys.StartSpeechSequence(steps, 113);
            return true;
        }
        if optionId == 3 {
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_zero_accept_pod", n"player", n"Cero", scnDialogLineType.Regular, 11.81));
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_rime_phone_outro", n"rime", n"Escarcha", scnDialogLineType.Regular, 13.56));
            this.m_sys.StartSpeechSequence(steps, 120);
            return true;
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

        if actionId == 101 || actionId == 111 || actionId == 112 || actionId == 113 {
            if qs.GetFact(n"dc_act00_stage") == 2 {
                this.ShowPayphoneDialogHub();
            }
            return;
        }
        if actionId == 120 {
            qs.SetFact(n"dc_p0_phone_greeted", 0);
            if qs.GetFact(n"dc_act00_stage") < 3 {
                qs.SetFact(n"dc_act00_stage", 3);
                if IsDefined(jm) {
                    jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/02_p0_grey_dock_phone", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
                }
                this.ActivateObjectiveStage(3, true);
            }
            return;
        }
        if actionId == 103 {
            this.m_sys.CompletePhase0AndBeginAct1(true);
            this.m_sys.PrewarmAndTeleport(new Vector4(-1120.00, 1785.00, 680.35, 1.00), 180.00, 1, 201);
            return;
        }
    }

    public final func OnPostTeleport(postActionId: Int32) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if postActionId == 101 {
            this.m_sys.ShowRelicBanner(n"dc_banner_p0_blackout", "[SIN RED] Sin cobertura móvil — Red únicamente por cable");
            if qs.GetFact(n"dc_wake_played") == 0 {
                qs.SetFact(n"dc_wake_played", 1);
                let steps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_zero_wake", n"player", n"Cero", scnDialogLineType.Regular, 33.96));
                this.m_sys.StartSpeechSequence(steps, 0);
            }
            return;
        }
        if postActionId == 102 {
            this.m_sys.ShowRelicBanner(n"dc_banner_p0_grid_enter", "[LA REJILLA] Enlace por cable activo — Calibra el Nodo de Hielo");
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_grid_intro", n"rime", n"Escarcha", scnDialogLineType.Regular, 20.37));
            this.m_sys.StartSpeechSequence(steps, 0);
            return;
        }
        if postActionId == 104 {
            if qs.GetFact(n"dc_p0_outro_played") == 0 {
                qs.SetFact(n"dc_p0_outro_played", 1);
                let outroSteps: array<ref<DeadChannelSpeechStep>>;
                ArrayPush(outroSteps, this.m_sys.MakeSpeechStep(n"dc_narr_p0_outro_narr", n"narrator", n"Narrador", scnDialogLineType.Regular, 22.68));
                ArrayPush(outroSteps, this.m_sys.MakeSpeechStep(n"dc_narr_p0_outro_v", n"v_narr", n"V", scnDialogLineType.Regular, 17.24));
                this.m_sys.StartSpeechSequence(outroSteps, 0);
            }
            return;
        }
    }

    private final func CompletePhase0InKabuki(player: ref<PlayerPuppet>) -> Void {
        this.m_sys.CompletePhase0AndBeginAct1(false);
        this.m_sys.PrewarmAndTeleport(new Vector4(-1150.40, 1659.55, 22.82, 1.00), -90.00, 0, 104);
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
        this.m_sys.PlaySfx(n"dc_sfx_tape_boot");
        if qs.GetFact(n"dc_act00_stage") < 2 {
            qs.SetFact(n"dc_act00_stage", 2);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/01_p0_kabuki_bridge", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            this.ActivateObjectiveStage(2, true);
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1120.00, 1732.00, 680.35, 1.00), 0.00, 1, 101);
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

        // 1 = Sarcófago 1986-X en Kabuki -> Menú Terminal (Archivo CRT / Enlazarse a Dársena Gris)
        if kind == 1 {
            if qs.GetFact(n"dc_act00_stage") >= 6 {
                this.m_sys.CompletePhase0AndBeginAct1(false);
                if IsDefined(this.m_sys.m_act01) {
                    return this.m_sys.m_act01.HandleInteraction(100);
                }
            }
            this.m_sys.ShowKabukiTerminalHub(false, qs.GetFact(n"dc_act00_stage") >= 2);
            return true;
        }

        // 7 = Consultar Archivo CRT 1984 en Ataúd 44 tras recoger ROM
        if kind == 7 {
            this.m_sys.OpenCrtArchiveTerminal(5, n"None", n"None", 0.00);
            return true;
        }

        // 2 = Descolgar cabina pública en Dársena Gris
        if kind == 2 {
            qs.SetFact(n"dc_p0_phone_greeted", 1);
            if IsDefined(this.m_sys.m_payphones) {
                this.m_sys.m_payphones.StopActiveRing();
            }
            this.m_sys.PlaySfx(n"dc_sfx_handset_pickup");
            let steps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_rime_phone_01", n"rime", n"Escarcha", scnDialogLineType.Regular, 29.96));
            this.m_sys.StartSpeechSequence(steps, 101);
            return true;
        }

        // 3 = Leer monitor CRT + recoger pase térmico y ROM en Ataúd 44
        if kind == 3 {
            if IsDefined(this.m_sys.m_hardwire) {
                this.m_sys.m_hardwire.HandleCrtRead(player);
            }
            return true;
        }

        // 4 = Conectar consola por cable con cartucho Kuang-0 -> La Rejilla
        if kind == 4 {
            if IsDefined(this.m_sys.m_hardwire) {
                this.m_sys.m_hardwire.HandleHardwireJackIn(player);
            }
            return true;
        }

        // 5 = Calibrar Nodo de Hielo en La Rejilla
        if kind == 5 {
            if IsDefined(this.m_sys.m_hardwire) {
                this.m_sys.m_hardwire.HandleIceCalibrate(player);
            }
            return true;
        }

        // 6 = Regresar a Kabuki desde Terminal de Anclaje 1986-X
        if kind == 6 {
            this.m_sys.PlaySfx(n"dc_sfx_tape_boot");
            this.CompletePhase0InKabuki(player);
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

    private final func SyncStageMappin(stage: Int32, loc: Int32) -> Void {
        let qPath: String = "quests/side_quest/dead_channel_p0_quest";
        let pPath: String = "quests/side_quest/dead_channel_p0_quest/phase_p0";
        if stage <= 0 || stage >= 7 {
            this.m_sys.SyncObjectivePinLoop(0, qPath, pPath, "", "", this.AllPinPaths());
            this.m_sys.ClearMappin();
            return;
        }
        let objPath: String = "";
        let descPath: String = "";
        this.ResolveStageObjAndDesc(stage, objPath, descPath);
        let pinPath: String = this.ResolveStagePinPath(stage, loc);
        this.m_sys.SyncObjectivePinLoop(stage, qPath, pPath, objPath, pinPath, this.AllPinPaths());

        let kabukiPinPos: Vector4 = new Vector4(this.m_kabukiTermPos.X, this.m_kabukiTermPos.Y, this.m_kabukiTermPos.Z + 1.45, 1.00);
        if stage == 1 || loc == 0 {
            this.m_sys.UpdateDynamicMappin(stage, objPath, stage == 1, kabukiPinPos, n"dc_mappin_p0_kabuki", "Archivo 1986-X (Canal Muerto)");
            return;
        }
        if stage == 2 {
            let ringPos: Vector4 = IsDefined(this.m_sys.m_payphones) ? this.m_sys.m_payphones.GetActiveRingingPos() : new Vector4(-1116.40, 1744.00, 680.00, 1.00);
            this.m_sys.UpdateDynamicMappin(stage, objPath, false, new Vector4(ringPos.X, ringPos.Y, ringPos.Z + 1.55, 1.00), n"dc_mappin_p0_alley_phone", "Dársena Gris: Cabina Telefónica");
            return;
        }
        if stage == 3 {
            let crtPos: Vector4 = this.m_sys.m_hardwire.GetCrtPos();
            this.m_sys.UpdateDynamicMappin(stage, objPath, false, new Vector4(crtPos.X, crtPos.Y, crtPos.Z + 1.55, 1.00), n"dc_mappin_p0_crt", "Ataúd 44: Monitor CRT e Impresora");
            return;
        }
        if stage == 4 {
            let deckPos: Vector4 = this.m_sys.m_hardwire.GetDeckPortPos();
            this.m_sys.UpdateDynamicMappin(stage, objPath, false, new Vector4(deckPos.X, deckPos.Y, deckPos.Z + 1.55, 1.00), n"dc_mappin_p0_deck", "Ataúd 44: Puerto de Consola por Cable");
            return;
        }
        if stage == 5 {
            if loc == 2 {
                let icePos: Vector4 = this.m_sys.m_hardwire.GetIceNodePos();
                this.m_sys.UpdateDynamicMappin(stage, objPath, false, new Vector4(icePos.X, icePos.Y, icePos.Z + 1.70, 1.00), n"dc_mappin_p0_ice", "La Rejilla: Nodo de Calibración de Hielo");
            } else {
                let deckPos5: Vector4 = this.m_sys.m_hardwire.GetDeckPortPos();
                this.m_sys.UpdateDynamicMappin(stage, objPath, false, new Vector4(deckPos5.X, deckPos5.Y, deckPos5.Z + 1.55, 1.00), n"dc_mappin_p0_deck", "Ataúd 44: Puerto de Consola por Cable");
            }
            return;
        }
        if stage == 6 {
            let retPos: Vector4 = this.m_sys.m_hardwire.GetReturnAnchorPos();
            this.m_sys.UpdateDynamicMappin(stage, objPath, false, new Vector4(retPos.X, retPos.Y, retPos.Z + 1.55, 1.00), n"dc_mappin_p0_return", "Terminal de Retorno 1986-X (Kabuki)");
            return;
        }
    }

    public final func Tick(player: ref<PlayerPuppet>, phoneOpen: Bool, fullGameplay: Bool) -> Float {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return 1.00;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        if !IsDefined(qs) {
            return 1.00;
        }

        let stage: Int32 = qs.GetFact(n"dc_act00_stage");
        if stage == 0 {
            if !fullGameplay || this.m_sys.m_sessionReadyTicks < 4 || !this.m_sys.HasReachedNightCityAct1(player) {
                return 0.70;
            }
            qs.SetFact(n"dc_act00_stage", 1);
            this.ActivateObjectiveStage(1, true);
            this.m_sys.ShowRelicBanner(n"dc_banner_p0_start", "[CANAL MUERTO] Archivo magnético 1986-X detectado en Kabuki");
            return 0.45;
        }

        let loc: Int32 = IsDefined(this.m_sys.m_worldLock) ? this.m_sys.m_worldLock.GetLocation() : 0;
        if stage >= 6 && qs.GetFact(n"dc_p0_done") == 0 && loc != 2 && !this.m_sys.m_isPlayingDialogueSequence {
            this.m_sys.CompletePhase0AndBeginAct1(loc == 1);
            return 0.15;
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
        }

        let ringBoothIdx: Int32 = -1;
        if loc == 1 && IsDefined(this.m_sys.m_payphones) {
            ringBoothIdx = this.m_sys.m_payphones.Tick(player, stage == 2, this.m_sys.m_isPlayingDialogueSequence, this.m_sys.IsDialogActive());
        }
        this.SyncStageMappin(stage, loc);

        let pPos: Vector4 = player.GetWorldPosition();
        if this.m_sys.IsGameplayReady(player) && this.m_sys.m_sessionReadyTicks >= 4 && qs.GetFact(n"dc_v040_migrated") == 0 {
            qs.SetFact(n"dc_v040_migrated", 1);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
        }

        if loc == 0 && this.m_sys.IsDialogActiveForOwner(n"dc_kabuki_terminal") && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) > 36.00 {
            this.m_sys.HideDialogChoices();
        }

        if loc == 0
            && stage == 1
            && fullGameplay
            && qs.GetFact(n"dc_narr_bridge_played") == 0
            && !phoneOpen
            && !this.m_sys.IsUiBlockingWorldInput()
            && !this.m_sys.IsDialogActive()
            && !this.m_sys.m_isPlayingDialogueSequence
            && this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 121.00
            && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 4.00 {
            qs.SetFact(n"dc_narr_bridge_played", 1);
            let bridgeSteps: array<ref<DeadChannelSpeechStep>>;
            ArrayPush(bridgeSteps, this.m_sys.MakeSpeechStep(n"dc_narr_p0_bridge", n"narrator", n"Narrador", scnDialogLineType.Regular, 31.00));
            ArrayPush(bridgeSteps, this.m_sys.MakeSpeechStep(n"dc_p0_v_bridge_react", n"v_narr", n"V", scnDialogLineType.Regular, 17.41));
            this.m_sys.StartSpeechSequence(bridgeSteps, 0);
        }

        if loc == 1 && stage == 2 && qs.GetFact(n"dc_p0_phone_greeted") > 0 && !phoneOpen && !this.m_sys.IsUiBlockingWorldInput() && !this.m_sys.m_isPlayingDialogueSequence && IsDefined(this.m_sys.m_payphones) {
            let phoneDistSq: Float = this.m_sys.ComputeDistanceSq(pPos, this.m_sys.m_payphones.GetActiveRingingPos());
            if phoneDistSq <= 42.25 {
                this.m_sys.HideWorldInteraction();
                if !this.m_sys.IsDialogActiveForOwner(n"dc_act00_payphone") {
                    this.ShowPayphoneDialogHub();
                }
                return 0.18;
            } else if phoneDistSq > 56.25 && this.m_sys.IsDialogActive() {
                this.m_sys.HideDialogChoices();
            }
        }

        if phoneOpen || this.m_sys.IsUiBlockingWorldInput() || this.m_sys.IsDialogActive() || this.m_sys.IsSpeechBlockingWorldInteraction() {
            this.m_sys.HideWorldInteraction();
            return 0.15;
        }

        let wantInteraction: Bool = false;
        if loc == 0 {
            if this.m_sys.ComputeDistanceSq(pPos, this.m_kabukiTermPos) <= 10.24 && AbsF(pPos.Z - this.m_kabukiTermPos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(1, n"dc_hub_kabuki_title", "Archivo de Cinta Magnética 1986-X", n"dc_crt_prompt_kabuki", "Acceder al Terminal 1986-X", false);
                wantInteraction = true;
            }
        } else if loc == 1 {
            if stage == 2 && ringBoothIdx >= 0 && qs.GetFact(n"dc_p0_phone_greeted") == 0 {
                this.m_sys.ShowWorldInteraction(2, n"dc_hub_payphone_title", "Cabina Telefónica Pública", n"dc_act_payphone_pickup", "Descolgar auricular", true);
                wantInteraction = true;
            } else if stage == 3 && IsDefined(this.m_sys.m_hardwire) {
                let crtPos: Vector4 = this.m_sys.m_hardwire.GetCrtPos();
                if this.m_sys.ComputeDistanceSq(pPos, crtPos) <= 4.84 && AbsF(pPos.Z - crtPos.Z) <= 2.40 {
                    this.m_sys.ShowWorldInteraction(3, n"dc_hub_crt_title", "Monitor CRT e Impresora Térmica", n"dc_act_crt_read", "Leer monitor CRT y recoger cartucho ROM", false);
                    wantInteraction = true;
                }
            } else if stage >= 4 && IsDefined(this.m_sys.m_hardwire) {
                let deckPos: Vector4 = this.m_sys.m_hardwire.GetDeckPortPos();
                let retPos: Vector4 = this.m_sys.m_hardwire.GetReturnAnchorPos();
                let crtPos2: Vector4 = this.m_sys.m_hardwire.GetCrtPos();
                if (stage == 4 || stage >= 7) && this.m_sys.ComputeDistanceSq(pPos, deckPos) <= 4.84 && AbsF(pPos.Z - deckPos.Z) <= 2.40 {
                    this.m_sys.ShowWorldInteraction(4, n"dc_hub_deck_title", "Puerto de Pared para Consola", n"dc_act_deck_jackin", "Insertar ROM «Kuang-0» y conectar por cable", false);
                    wantInteraction = true;
                } else if stage >= 6 && this.m_sys.ComputeDistanceSq(pPos, retPos) <= 5.76 && AbsF(pPos.Z - retPos.Z) <= 2.40 {
                    this.m_sys.ShowWorldInteraction(6, n"dc_hub_return_title", "Terminal de Retorno 1986-X", n"dc_act_return_kabuki", "Desconectar y regresar a Kabuki", false);
                    wantInteraction = true;
                } else if this.m_sys.ComputeDistanceSq(pPos, crtPos2) <= 3.24 && AbsF(pPos.Z - crtPos2.Z) <= 2.40 {
                    this.m_sys.ShowWorldInteraction(7, n"dc_hub_crt_title", "Monitor CRT e Impresora Térmica", n"dc_crt_prompt_read", "Consultar Archivo CRT 1984", false);
                    wantInteraction = true;
                }
            }
        } else if loc == 2 && IsDefined(this.m_sys.m_hardwire) {
            let icePos: Vector4 = this.m_sys.m_hardwire.GetIceNodePos();
            if stage == 5 && this.m_sys.ComputeDistanceSq(pPos, icePos) <= 9.00 && AbsF(pPos.Z - icePos.Z) <= 2.60 {
                this.m_sys.ShowWorldInteraction(5, n"dc_hub_ice_title", "Nodo de Calibración de Hielo", n"dc_act_ice_calibrate", "Ejecutar pulso de calibración Kuang-0", false);
                wantInteraction = true;
            }
        }

        if !wantInteraction {
            this.m_sys.HideWorldInteraction();
        }
        return loc > 0 ? 0.14 : 0.25;
    }
}
