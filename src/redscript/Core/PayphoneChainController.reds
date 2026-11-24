// Canal Muerto / Dead Channel — Sequential Public Payphone Chain Controller (Grey Dock)
module DeadChannel

public class PayphoneChainController {
    private let m_sys: wref<DeadChannelSystem>;
    private let m_boothIds: array<EntityID>;
    private let m_activeIndex: Int32;
    private let m_ringGlowId: EntityID;
    private let m_lastRingAt: Float;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.ResetRuntime();
    }

    public final func ResetRuntime() -> Void {
        ArrayClear(this.m_boothIds);
        ArrayPush(this.m_boothIds, new EntityID());
        ArrayPush(this.m_boothIds, new EntityID());
        ArrayPush(this.m_boothIds, new EntityID());
        ArrayPush(this.m_boothIds, new EntityID());
        this.m_activeIndex = -1;
        this.m_ringGlowId = new EntityID();
        this.m_lastRingAt = -999.00;
    }

    public final func GetBoothPos(idx: Int32) -> Vector4 {
        if idx == 0 {
            return new Vector4(-1116.40, 1744.00, 680.00, 1.00);
        }
        if idx == 1 {
            return new Vector4(-1116.40, 1756.00, 680.00, 1.00);
        }
        if idx == 2 {
            return new Vector4(-1116.40, 1766.00, 680.00, 1.00);
        }
        return new Vector4(-1116.40, 1780.50, 680.00, 1.00);
    }

    private final func GetBoothTag(idx: Int32) -> CName {
        if idx == 0 {
            return n"DeadChannelPayphone0";
        }
        if idx == 1 {
            return n"DeadChannelPayphone1";
        }
        if idx == 2 {
            return n"DeadChannelPayphone2";
        }
        return n"DeadChannelPayphone3";
    }

    public final func EnsureBoothsSpawned() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if !IsDefined(ses) || !ses.IsReady() {
            return;
        }
        let i: Int32 = 0;
        while i < 4 {
            if !this.m_sys.IsStaticPropAliveOrSpawning(this.m_boothIds[i]) {
                let tag: CName = this.GetBoothTag(i);
                ses.DespawnTagged(tag);
                this.m_boothIds[i] = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_payphone_unit.ent",
                    this.GetBoothPos(i),
                    -90.00,
                    tag
                );
            }
            i += 1;
        }
    }

    public final func StopActiveRing() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        if this.m_activeIndex >= 0 && this.m_activeIndex < ArraySize(this.m_boothIds) {
            let bId: EntityID = this.m_boothIds[this.m_activeIndex];
            if EntityID.IsDefined(bId) {
                DeadChannelAudioBridge.StopSpatialSfx(game, n"dc_sfx_payphone_ring", bId, n"DeadChannelPayphone");
            }
        }
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelPayphoneRingGlow");
        }
        this.m_ringGlowId = new EntityID();
        this.m_activeIndex = -1;
        this.m_lastRingAt = -999.00;
    }

    public final func Cleanup() -> Void {
        this.StopActiveRing();
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();
        if IsDefined(ses) {
            ses.DespawnTagged(n"DeadChannelPayphone0");
            ses.DespawnTagged(n"DeadChannelPayphone1");
            ses.DespawnTagged(n"DeadChannelPayphone2");
            ses.DespawnTagged(n"DeadChannelPayphone3");
            ses.DespawnTagged(n"DeadChannelPayphoneRingGlow");
        }
        this.ResetRuntime();
    }

    public final func GetActiveIndex() -> Int32 {
        return this.m_activeIndex >= 0 && this.m_activeIndex < 4 ? this.m_activeIndex : 0;
    }

    public final func GetActiveRingingPos() -> Vector4 {
        if this.m_activeIndex >= 0 && this.m_activeIndex < 4 {
            return this.GetBoothPos(this.m_activeIndex);
        }
        return this.GetBoothPos(0);
    }

    public final func Tick(player: ref<PlayerPuppet>, shouldRing: Bool, isPlayingSpeech: Bool, isDialogActive: Bool) -> Int32 {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return -1;
        }
        this.EnsureBoothsSpawned();
        if !shouldRing {
            if this.m_activeIndex >= 0 || EntityID.IsDefined(this.m_ringGlowId) {
                this.StopActiveRing();
            }
            return -1;
        }

        let pPos: Vector4 = player.GetWorldPosition();
        let targetIdx: Int32 = 0;
        if pPos.Y >= 1773.25 {
            targetIdx = 3;
        } else if pPos.Y >= 1761.00 {
            targetIdx = 2;
        } else if pPos.Y >= 1750.00 {
            targetIdx = 1;
        }

        let game: GameInstance = this.m_sys.GetGameInstance();
        let ses: ref<StaticEntitySystem> = GameInstance.GetStaticEntitySystem();

        if targetIdx != this.m_activeIndex {
            this.StopActiveRing();
            this.m_activeIndex = targetIdx;
            if IsDefined(ses) && ses.IsReady() {
                this.m_ringGlowId = this.m_sys.SpawnStaticProp(
                    r"dead_channel\\entities\\dc_payphone_ring_glow.ent",
                    this.GetBoothPos(targetIdx),
                    -90.00,
                    n"DeadChannelPayphoneRingGlow"
                );
            }
            this.m_lastRingAt = -999.00;
        }

        if !isPlayingSpeech && !isDialogActive && IsDefined(ses) && ses.IsSpawned(this.m_boothIds[targetIdx]) {
            let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
            if now - this.m_lastRingAt >= 3.40 {
                this.m_lastRingAt = now;
                DeadChannelAudioBridge.PlaySpatialSfx(
                    game,
                    n"dc_sfx_payphone_ring",
                    this.m_boothIds[targetIdx],
                    n"DeadChannelPayphone",
                    player
                );
            }
        }

        let bPos: Vector4 = this.GetBoothPos(targetIdx);
        if this.m_sys.ComputeDistanceSq(pPos, bPos) <= 9.00 && AbsF(pPos.Z - bPos.Z) <= 2.40 {
            return targetIdx;
        }
        return -1;
    }
}
