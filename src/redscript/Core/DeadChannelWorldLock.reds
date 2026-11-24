// Canal Muerto / Dead Channel — Wireless Blackout & Atmosphere Controller
module DeadChannel

public class DeadChannelWorldLock {
    private let m_sys: wref<DeadChannelSystem>;
    private let m_appliedNoPhone: Bool;
    private let m_weatherAppliedLoc: Int32;
    private let m_lastBlockNoticeAt: Float;

    public final func Init(sys: ref<DeadChannelSystem>) -> Void {
        this.m_sys = sys;
        this.ResetRuntime();
    }

    public final func ResetRuntime() -> Void {
        this.m_appliedNoPhone = false;
        this.m_weatherAppliedLoc = 0;
        this.m_lastBlockNoticeAt = -999.00;
    }

    public final func IsOffGridActive() -> Bool {
        if !IsDefined(this.m_sys) {
            return false;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        return IsDefined(qs) && qs.GetFact(n"dc_in_world") > 0;
    }

    public final func GetLocation() -> Int32 {
        if !IsDefined(this.m_sys) {
            return 0;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        if !IsDefined(qs) || qs.GetFact(n"dc_in_world") == 0 {
            return 0;
        }
        return qs.GetFact(n"dc_location");
    }

    public final func NotifyBlockedAction(isQuickhack: Bool) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if now - this.m_lastBlockNoticeAt < 1.80 {
            return;
        }
        this.m_lastBlockNoticeAt = now;
        if isQuickhack {
            this.m_sys.ShowRelicBanner(n"dc_msg_no_quickhack", "SIN WI-FI // Conecta tu consola físicamente a un puerto de pared");
        } else {
            this.m_sys.ShowRelicBanner(n"dc_msg_no_phone", "SIN COBERTURA MÓVIL // Usa cabinas públicas y terminales fijos");
        }
    }

    public final func SyncEnvironment(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_sys) || !IsDefined(player) {
            return;
        }
        let game: GameInstance = this.m_sys.GetGameInstance();
        let offGrid: Bool = this.IsOffGridActive();
        let loc: Int32 = this.GetLocation();
        this.m_sys.SetBrokenBeaconVanillaSuppressed(offGrid && (loc == 3 || loc == 6));
        this.m_sys.SetClinicVanillaSuppressed(offGrid && (loc == 5 || loc == 4));
        this.m_sys.SetMikoshiVaultVariantActive(offGrid && loc >= 7 && loc <= 9);
        this.m_sys.SetOrbitalStationActive((offGrid && loc == 10) || this.m_sys.IsOrbitalPrewarmActive());
        this.m_sys.SetVillaMarfilLightingActive(offGrid && loc == 11);

        if offGrid {
            if !this.m_appliedNoPhone || !StatusEffectSystem.ObjectHasStatusEffect(player, t"GameplayRestriction.NoPhone") {
                StatusEffectHelper.ApplyStatusEffect(player, t"GameplayRestriction.NoPhone");
                this.m_appliedNoPhone = true;
            }
            let ws: ref<WeatherSystem> = GameInstance.GetWeatherSystem(game);
            if IsDefined(ws) && this.m_weatherAppliedLoc != loc {
                if loc == 1 || loc == 4 {
                    ws.SetWeather(n"24h_weather_rain", 0.35, 10u);
                    this.m_weatherAppliedLoc = loc;
                } else if loc == 11 {
                    ws.SetWeather(n"24h_weather_rain", 0.25, 10u);
                    this.m_weatherAppliedLoc = 11;
                } else if loc == 10 {
                    ws.SetWeather(n"24h_weather_sunny", 0.15, 10u);
                    this.m_weatherAppliedLoc = 10;
                } else if loc == 3 || loc == 5 || loc == 6 || loc == 7 || loc == 8 || loc == 9 {
                    ws.SetWeather(n"24h_weather_cloudy", 0.15, 10u);
                    this.m_weatherAppliedLoc = loc;
                } else if loc == 2 || loc == 12 || loc == 13 {
                    if !ws.SetWeather(n"24h_weather_fog", 0.25, 10u) {
                        ws.SetWeather(n"24h_weather_cloudy", 0.25, 10u);
                    }
                    this.m_weatherAppliedLoc = loc;
                }
            }
        } else {
            if this.m_appliedNoPhone || StatusEffectSystem.ObjectHasStatusEffect(player, t"GameplayRestriction.NoPhone") {
                StatusEffectHelper.RemoveStatusEffect(player, t"GameplayRestriction.NoPhone");
            }
            this.m_appliedNoPhone = false;
            if this.m_weatherAppliedLoc != 0 {
                let ws: ref<WeatherSystem> = GameInstance.GetWeatherSystem(game);
                if IsDefined(ws) {
                    ws.ResetWeather(true, 1.00);
                }
                this.m_weatherAppliedLoc = 0;
            }
        }
    }

    public final func SetOffGridState(player: ref<PlayerPuppet>, inWorld: Bool, location: Int32) -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let qs: ref<QuestsSystem> = GameInstance.GetQuestsSystem(this.m_sys.GetGameInstance());
        if IsDefined(qs) {
            qs.SetFact(n"dc_in_world", inWorld ? 1 : 0);
            qs.SetFact(n"dc_location", inWorld ? location : 0);
        }
        this.m_weatherAppliedLoc = -1;
        if IsDefined(player) {
            this.SyncEnvironment(player);
        }
    }
}

@wrapMethod(PhoneSystem)
private final func OnUsePhone(request: ref<UsePhoneRequest>) -> Void {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(this.GetGameInstance());
    if IsDefined(sys) && sys.IsOffGridActive() {
        sys.NotifyWirelessBlocked(false);
        return;
    }
    wrappedMethod(request);
}

@wrapMethod(QuickhacksListGameController)
private final func SetVisibility(value: Bool) -> Void {
    if value {
        let pc: wref<GameObject> = this.GetPlayerControlledObject();
        if IsDefined(pc) {
            let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(pc.GetGame());
            if IsDefined(sys) && sys.IsOffGridActive() {
                sys.NotifyWirelessBlocked(true);
                wrappedMethod(false);
                return;
            }
        }
    }
    wrappedMethod(value);
}

@wrapMethod(QuickhacksListGameController)
private final func ApplyQuickHack(shouldUseUI: Bool) -> Bool {
    let pc: wref<GameObject> = this.GetPlayerControlledObject();
    if IsDefined(pc) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(pc.GetGame());
        if IsDefined(sys) && sys.IsOffGridActive() {
            sys.NotifyWirelessBlocked(true);
            return false;
        }
    }
    return wrappedMethod(shouldUseUI);
}

@wrapMethod(JournalNotificationQueue)
protected cb func OnNewLocationDiscovered(newLocation: Bool) -> Bool {
    if newLocation {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
        if IsDefined(sys) && sys.IsOffGridActive() {
            let areaName: String = sys.GetManagedLocationDisplayName(sys.GetCurrentLocation());
            if StrLen(areaName) > 0 {
                let notificationData: gameuiGenericNotificationData;
                let userData: ref<QuestUpdateNotificationViewData> = new QuestUpdateNotificationViewData();
                userData.title = areaName;
                userData.text = "Watson";
                userData.animation = n"notification_LocationAdded";
                userData.soundEvent = n"ui_phone_sms";
                userData.soundAction = n"OnOpen";
                notificationData.time = this.m_showDuration;
                notificationData.widgetLibraryItemName = n"notification_LocationAdded";
                notificationData.notificationData = userData;
                this.AddNewNotificationData(notificationData);
                return true;
            }
        }
    }
    return wrappedMethod(newLocation);
}

@replaceMethod(NewLocationNotification)
public native func SetNotificationData(notificationData: ref<GenericNotificationViewData>) -> Void {
  let iconRecord: ref<UIIcon_Record>;
  let playbackOptions: inkAnimOptions;
  this.m_questNotificationData = notificationData as QuestUpdateNotificationViewData;
  if IsDefined(this.m_animProxy) {
    this.m_animProxy.Stop();
    this.m_animProxy = null;
  };
  let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
  if IsDefined(sys) && sys.IsOffGridActive() {
    let areaName: String = sys.GetManagedLocationDisplayName(sys.GetCurrentLocation());
    if StrLen(areaName) > 0 {
      inkTextRef.SetText(this.districtName, areaName);
      inkWidgetRef.SetVisible(this.districtIcon, false);
      inkWidgetRef.SetVisible(this.districtFluffIcon, false);
      inkWidgetRef.SetScale(this.districtIcon, new Vector2(0.00, 0.00));
      inkWidgetRef.SetScale(this.districtFluffIcon, new Vector2(0.00, 0.00));
      this.GetBlackboardSystem().Get(GetAllBlackboardDefs().UIGameData).SetInt(GetAllBlackboardDefs().UIGameData.NotificationJournalHash, this.m_questNotificationData.entryHash);
      this.m_animProxy = this.PlayLibraryAnimation(this.m_questNotificationData.animation, playbackOptions);
      super.SetNotificationData(notificationData);
      return;
    }
  }
  inkWidgetRef.SetVisible(this.districtIcon, true);
  inkWidgetRef.SetVisible(this.districtFluffIcon, true);
  inkWidgetRef.SetScale(this.districtIcon, new Vector2(1.00, 1.00));
  inkWidgetRef.SetScale(this.districtFluffIcon, new Vector2(1.00, 1.00));
  inkTextRef.SetText(this.districtName, this.m_questNotificationData.title);
  if Equals(this.m_questNotificationData.title, "LocKey#94398") {
    inkImageRef.SetTexturePart(this.districtIcon, n"ico_district_westbrook_large");
    inkImageRef.SetTexturePart(this.districtFluffIcon, n"ico_district_westbrook_large");
  } else {
    iconRecord = TweakDBInterface.GetUIIconRecord(TDBID.Create("UIIcon." + this.m_questNotificationData.text));
    if IsDefined(iconRecord) {
      inkImageRef.SetTexturePart(this.districtIcon, iconRecord.AtlasPartName());
      inkImageRef.SetTexturePart(this.districtFluffIcon, iconRecord.AtlasPartName());
    }
  }
  this.GetBlackboardSystem().Get(GetAllBlackboardDefs().UIGameData).SetInt(GetAllBlackboardDefs().UIGameData.NotificationJournalHash, this.m_questNotificationData.entryHash);
  this.m_animProxy = this.PlayLibraryAnimation(this.m_questNotificationData.animation, playbackOptions);
  super.SetNotificationData(notificationData);
}

@wrapMethod(MinimapContainerController)
protected cb func OnLocationUpdated(value: String) -> Bool {
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) && sys.IsOffGridActive() {
        let areaName: String = sys.GetManagedLocationDisplayName(sys.GetCurrentLocation());
        if StrLen(areaName) > 0 {
            return wrappedMethod(areaName);
        }
    }
    return wrappedMethod(value);
}
