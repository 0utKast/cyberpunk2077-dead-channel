// Canal Muerto / Dead Channel — Hardwire Console, ROM Cartridge & Grid Calibration
module DeadChannel

public class HardwireDeckSystem {
    private let m_sys: wref<DeadChannelSystem>;
    private let m_crtDeskId: EntityID;
    private let m_deckStationId: EntityID;
    private let m_returnAnchorId: EntityID;
    private let m_iceNodeId: EntityID;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.ResetRuntime();
    }

    public final func ResetRuntime() -> Void {
        this.m_crtDeskId = new EntityID();
        this.m_deckStationId = new EntityID();
        this.m_returnAnchorId = new EntityID();
        this.m_iceNodeId = new EntityID();
    }

    public final func GetCrtPos() -> Vector4 = new Vector4(-1121.80, 1793.80, 680.00, 1.00);
    public final func GetDeckPortPos() -> Vector4 = new Vector4(-1118.20, 1793.80, 680.00, 1.00);
    public final func GetReturnAnchorPos() -> Vector4 = new Vector4(-1120.00, 1728.50, 680.00, 1.00);
    public final func GetIceNodePos() -> Vector4 = new Vector4(-1120.00, 1938.50, -320.00, 1.00);

    public final func EnsureGreyDockPropsSpawned() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return;
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_crtDeskId) {
            ses.DespawnTagged(n"DeadChannelCrtDesk");
            this.m_crtDeskId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_crt_printer_desk.ent",
                this.GetCrtPos(),
                0.00,
                n"DeadChannelCrtDesk"
            );
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_deckStationId) {
            ses.DespawnTagged(n"DeadChannelDeckStation");
            this.m_deckStationId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_hardwire_deck_station.ent",
                this.GetDeckPortPos(),
                0.00,
                n"DeadChannelDeckStation"
            );
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_returnAnchorId) {
            ses.DespawnTagged(n"DeadChannelReturnAnchor");
            this.m_returnAnchorId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_return_anchor_terminal.ent",
                this.GetReturnAnchorPos(),
                180.00,
                n"DeadChannelReturnAnchor"
            );
        }
    }

    public final func EnsureGridPropsSpawned() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return;
        }
        if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_iceNodeId) {
            ses.DespawnTagged(n"DeadChannelIceNode");
            this.m_iceNodeId = this.m_sys.SpawnStaticProp(
                r"dead_channel\\entities\\dc_grid_ice_node.ent",
                this.GetIceNodePos(),
                0.00,
                n"DeadChannelIceNode"
            );
        }
    }

    public final func CleanupGreyDockProps() -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelCrtDesk");
            ses.DespawnTagged(n"DeadChannelDeckStation");
            ses.DespawnTagged(n"DeadChannelReturnAnchor");
        }
        this.m_crtDeskId = new EntityID();
        this.m_deckStationId = new EntityID();
        this.m_returnAnchorId = new EntityID();
    }

    public final func CleanupGridProps() -> Void {
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelIceNode");
        }
        this.m_iceNodeId = new EntityID();
    }

    public final func HandleCrtRead(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let ts: ref<TransactionSystem> = GameInstance.GetTransactionSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);

        this.m_sys.PlaySfx(n"dc_sfx_thermal_print");

        if IsDefined(ts) {
            if ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_ThermalPass")) == 0 {
                ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_ThermalPass"), 1);
            }
            if ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.DeadChannel_DiagRomCartridge")) == 0 {
                ts.GiveItem(player, ItemID.FromTDBID(t"Items.DeadChannel_DiagRomCartridge"), 1);
            }
        }
        if IsDefined(jm) {
            jm.ChangeEntryState("onscreens/dead_channel_shards/dc_shard_p0_ataud44", "gameJournalOnscreen", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
            jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/03_p0_ataud44_crt", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
        }

        qs.SetFact(n"dc_act00_stage", 4);
        this.m_sys.ShowRelicBanner(n"dc_banner_p0_crt_read", "[ATAÚD 44] Cartucho ROM «Kuang-0» recogido — Conéctalo al puerto de pared a tu derecha");
        if IsDefined(this.m_sys.m_act00) {
            this.m_sys.m_act00.ActivateObjectiveStage(4, true);
        }
        if IsDefined(qs) {
            qs.SetFact(n"dc_p0_crt_read", 1);
        }
        this.m_sys.SyncUnlockedArchiveJournalEntries();
        this.m_sys.OpenCrtArchiveTerminal(5, n"dc_narr_p0_coffin44", n"dc_p0_narr_coffin44", 18.91);
    }

    public final func HandleHardwireJackIn(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);

        this.m_sys.PlaySfx(n"dc_sfx_deck_jack_in");
        qs.SetFact(n"dc_hardwired_active", 1);
        qs.SetFact(n"dc_rom_inserted", 1);
        if qs.GetFact(n"dc_act00_stage") < 5 {
            qs.SetFact(n"dc_act00_stage", 5);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/04_p0_hardwire_jack", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            if IsDefined(this.m_sys.m_act00) {
                this.m_sys.m_act00.ActivateObjectiveStage(5, true);
            }
        }
        this.m_sys.PrewarmAndTeleport(new Vector4(-1120.00, 1920.00, -319.65, 1.00), 0.00, 2, 102);
    }

    public final func HandleIceCalibrate(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(game);
        let jm: ref<JournalManager> = GameInstance.GetJournalManager(game);

        this.m_sys.PlaySfx(n"dc_sfx_ice_pulse");
        this.m_sys.ShowRelicBanner(n"dc_banner_p0_ice_done", "[LA REJILLA] Calibración completada — Volviendo a Ataúd 44");
        qs.SetFact(n"dc_hardwired_active", 0);

        if qs.GetFact(n"dc_act00_stage") < 6 {
            qs.SetFact(n"dc_act00_stage", 6);
            if IsDefined(jm) {
                jm.ChangeEntryState("quests/side_quest/dead_channel_p0_quest/phase_p0/05_p0_grid_calibrate", "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
            }
            if IsDefined(this.m_sys.m_act00) {
                this.m_sys.m_act00.ActivateObjectiveStage(6, true);
            }
        }

        let steps: array<ref<DeadChannelSpeechStep>>;
        ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_p0_grid_complete", n"rime", n"Escarcha", scnDialogLineType.Regular, 11.40));
        if IsDefined(qs) && qs.GetFact(n"dc_p0_narr_grid_after") == 0 {
            qs.SetFact(n"dc_p0_narr_grid_after", 1);
            this.m_sys.SyncUnlockedArchiveJournalEntries();
            ArrayPush(steps, this.m_sys.MakeSpeechStep(n"dc_narr_p0_grid_after", n"v_narr", n"V", scnDialogLineType.Regular, 15.38));
        }
        this.m_sys.StartSpeechSequence(steps, 103);
    }
}
