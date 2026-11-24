"""
Generates CR2W entity templates for Canal Muerto / Dead Channel (v0.3.0 Hybrid World)
and removes any legacy worldStreamingBlock/worldStreamingSector files (incompatible with
Cyberpunk 2077 Patch 2.5's worldNodeDataBuffer layout when built via WolvenKit 9.1.1):

  wolvenkit_src/archive/dead_channel/entities/
    - dc_alley_collider_shell.ent.json  (Closed rainy Payphone Alley + Ataúd 44 + West/East doors)
    - dc_grid_collider_shell.ent.json   (World Static colliders + La Rejilla meshes & lights)
    - dc_kabuki_sarcophagus.ent.json
    - dc_payphone_unit.ent.json
    - dc_payphone_ring_glow.ent.json
    - dc_crt_printer_desk.ent.json
    - dc_hardwire_deck_station.ent.json
    - dc_return_anchor_terminal.ent.json
    - dc_grid_ice_node.ent.json
    - dc_alley_hardwire_box.ent.json
    - dc_alley_hv_capacitor.ent.json
    - dc_clinic_electrode_console.ent.json
    - dc_door_transition_node.ent.json
    - dc_sable_booth_table.ent.json
"""

from __future__ import annotations

import copy
import json
import math
import shutil
from pathlib import Path
from typing import Any

MOD_ROOT = Path(__file__).resolve().parent.parent
WORKSPACE_ROOT = MOD_ROOT.parent.parent
HEIGUI_ENT_DIR = WORKSPACE_ROOT / "mods" / "hei_gui_stealth" / "wolvenkit_src" / "archive" / "hei_gui_stealth" / "entities"
OUT_BASE = MOD_ROOT / "wolvenkit_src" / "archive" / "dead_channel"
OUT_SECTORS_DIR = OUT_BASE / "sectors"
OUT_ENT_DIR = OUT_BASE / "entities"

FIXED_POINT_SCALE = 131072.0

# Verified Base-Game Meshes (100% Cyberpunk 2077 2.x Base Game — 0 ep1)
MESH_FLOOR_CAPSULE = "base\\environment\\architecture\\common\\soundproof_capsule_a\\soundproof_capsule_a_floor_w200_l200_aa.mesh"
MESH_ROOF_CAPSULE = "base\\environment\\architecture\\common\\soundproof_capsule_a\\soundproof_capsule_a_roof__w200_l200_aa.mesh"
MESH_WINDOW_CAPSULE = "base\\environment\\architecture\\common\\soundproof_capsule_a\\soundproof_capsule_a_window_w200_h360_aa.mesh"
MESH_IND_WALL_C = "base\\environment\\architecture\\common\\concrete_wall_a\\industrial_wall_a_h300_l300_c.mesh"
MESH_JPN_CAPSULE_BLDG = "base\\environment\\architecture\\westbrook\\japan_town\\wbr_jpn_capsule_a.mesh"
MESH_NEON_HOTEL_PODS = "base\\environment\\decoration\\advertising\\signage\\neon_japanese_text\\neon_hotel_vacant_pods_f_large.mesh"
MESH_POOR_BED = "base\\environment\\decoration\\furniture\\bedroom\\poor_furniture\\poor_furniture_bed_double_b.mesh"

MESH_CS_FLOOR_TILE = "base\\environment\\quests\\q116_mikoshi_cyberspace\\mikoshi_cs_square_deco_floor_a.mesh"
MESH_CS_PLATFORM = "base\\environment\\quests\\q116_mikoshi_cyberspace\\mikoshi_cs_prison_archi_platform_a.mesh"
MESH_CS_PYRAMID = "base\\environment\\quests\\q116_mikoshi_cyberspace\\mikoshi_cs_pyramid.mesh"
MESH_CS_FRONTIER = "base\\environment\\quests\\q116_mikoshi_cyberspace\\mikoshi_cs_portal_frontier_a.mesh"

MESH_SERVICE_COMPUTER = "base\\environment\\decoration\\electronics\\service\\service_computer\\service_computer_b.mesh"
MESH_TERMINAL_ENTROPY = "base\\environment\\decoration\\electronics\\devices\\device_data_terminal\\device_data_terminal_a_entropy.mesh"
MESH_TERMINAL_NEOMIL = "base\\environment\\decoration\\electronics\\devices\\device_data_terminal\\device_data_terminal_c_neomilitary.mesh"
MESH_HARDWARE_TERMINAL = "base\\environment\\decoration\\electronics\\hardware\\hardware_terminal\\hardware_terminal_a.mesh"
MESH_CYBERDECK_BASE = "base\\environment\\decoration\\unique\\quest\\q108\\q108_cyberdeck\\q108_cyberdeck_a_base_a.mesh"
MESH_CYBERDECK_SCREEN = "base\\environment\\decoration\\unique\\quest\\q108\\q108_cyberdeck\\q108_cyberdeck_a_screen_a.mesh"
MESH_SHARD = "base\\environment\\decoration\\electronics\\hardware\\shard\\shard_a.mesh"
MESH_ELEC_BOX_H = "base\\environment\\decoration\\public_utility\\generator\\electrical_box\\electrical_box_h.mesh"
MESH_SCREEN_4X3 = "base\\environment\\decoration\\electronics\\devices\\screen_device\\screen_device_c_4x3.mesh"
MESH_OLD_PHONE_BASE = "base\\items\\quest\\q302__old_phone\\q302__old_phone_base.mesh"
MESH_OLD_PHONE_HANDSET = "base\\items\\quest\\q302__old_phone\\q302_old_phone.mesh"
MESH_ANTENNA_NEOMIL = "base\\environment\\decoration\\unique\\ow\\antenna_small_access_point\\antenna_small_access_point_neomilitary_b.mesh"
MESH_TERMINAL_KITSCH = "base\\environment\\decoration\\electronics\\devices\\device_data_terminal\\device_data_terminal_b_kitsch.mesh"
MESH_ELEC_BOX_D = "base\\environment\\decoration\\public_utility\\generator\\electrical_box\\electrical_box_d.mesh"
MESH_SURGICAL_MACHINE = "base\\environment\\decoration\\electronics\\medical\\surgical_machine\\surgical_machine_a.mesh"
MESH_CYBERWARE_POD = "base\\items\\interactive\\medical\\int_medical_002__cyberware_container\\int_medical_002__cyberware_container_01.mesh"
MESH_PACKING_CRATE_B = "base\\environment\\decoration\\containers\\crates\\packing_crates\\packing_crate_b.mesh"
MESH_ROAD_BARRIER_B = "base\\environment\\decoration\\public_utility\\roadblock\\road_barrier\\road_barrier_b.mesh"

# Verified Real Cyberpunk 2077 Single Sliding Door + Frame Meshes (from entropy_c_baremetal_rusty.ent — 0 ep1)
MESH_DOOR_SLIDING_C = "base\\environment\\decoration\\doors\\sliding\\door_sliding_c.mesh"
MESH_DOOR_CASING_A = "base\\environment\\decoration\\doors\\sliding\\door_sliding_casing_single_a.mesh"
MESH_DOOR_FRAME_A = "base\\environment\\decoration\\doors\\door_frame\\door_frame_single_a.mesh"
MESH_DOOR_HANDLE_A = "base\\environment\\decoration\\doors\\door_devices\\door_handle_a_entropy.mesh"
MESH_DOOR_LIGHT_A = "base\\environment\\decoration\\doors\\door_devices\\door_light_a_entropy.mesh"

# Verified Base-Game Diner Booth Furniture Meshes (0 ep1)
MESH_DINER_SOFA_02A = "base\\environment\\decoration\\furniture\\restaurant\\diner_sofa_02\\diner_sofa_02_a.mesh"
MESH_POOR_TABLE_B = "base\\environment\\decoration\\furniture\\outdoor\\poor_utility_table\\poor_utility_table_b.mesh"
MESH_BAR_LOUNGE_CHAIR_D = "base\\environment\\decoration\\furniture\\restaurant\\bar_lounge_chair\\bar_lounge_chair_d.mesh"

# Verified Base-Game 3D Signage Letter Meshes (0 ep1)
MESH_LETTER_K = "base\\environment\\decoration\\advertising\\signage\\konpeki_plaza_facade_logo\\konpeki_letters_k.mesh"
MESH_LETTER_O = "base\\environment\\decoration\\advertising\\signage\\konpeki_plaza_facade_logo\\konpeki_letters_o.mesh"
MESH_LETTER_G = "base\\environment\\decoration\\advertising\\signage\\konpeki_plaza_facade_logo\\konpeki_letters_g.mesh"
MESH_LETTER_A = "base\\environment\\decoration\\advertising\\signage\\konpeki_plaza_facade_logo\\konpeki_letters_a.mesh"

DOOR_MESH_SPECS: tuple[tuple[str, str, str, tuple[float, float, float], float], ...] = (
    ("leaf", MESH_DOOR_SLIDING_C, "bare_rusty", (0.75, 0.00, 0.00), 0.0),
    ("casing", MESH_DOOR_CASING_A, "default", (0.00, 0.00, 0.00), 0.0),
    ("frame_front", MESH_DOOR_FRAME_A, "default", (0.00, 0.10, 0.00), 0.0),
    ("frame_back", MESH_DOOR_FRAME_A, "default", (0.00, -0.10, 0.00), 180.0),
    ("handle", MESH_DOOR_HANDLE_A, "default", (-0.55, 0.00, 1.15), 0.0),
    ("light", MESH_DOOR_LIGHT_A, "default", (0.00, 0.23, 2.53), 0.0),
)


def _make_framed_door_items(
    prefix: str,
    cx: float,
    cy: float,
    cz: float,
    facing_yaw_deg: float,
    auto_hide: float = 180.0,
) -> list[dict[str, Any]]:
    """Build world placements for a real framed sliding door facing +Y rotated by facing_yaw_deg."""
    rad = math.radians(facing_yaw_deg)
    ca, sa = math.cos(rad), math.sin(rad)
    items: list[dict[str, Any]] = []
    for suffix, mesh_path, app, (lx, ly, lz), lyaw in DOOR_MESH_SPECS:
        wx = cx + lx * ca - ly * sa
        wy = cy + lx * sa + ly * ca
        wz = cz + lz
        items.append(
            {
                "name": f"{prefix}_{suffix}",
                "mesh": mesh_path,
                "appearance": app,
                "pos": (round(wx, 4), round(wy, 4), round(wz, 4)),
                "scale": (1.0, 1.0, 1.0),
                "yaw": facing_yaw_deg + lyaw,
                "auto_hide": auto_hide,
            }
        )
    return items


def _meters_to_bits(meters: float) -> int:
    return int(round(meters * FIXED_POINT_SCALE))


def _yaw_deg_to_quat(yaw_deg: float) -> dict[str, Any]:
    rad = math.radians(yaw_deg) * 0.5
    return {
        "$type": "Quaternion",
        "i": 0.0,
        "j": 0.0,
        "k": round(math.sin(rad), 6),
        "r": round(math.cos(rad), 6),
    }


def _set_pos_meters(comp: dict[str, Any], x: float, y: float, z: float, yaw_deg: float = 0.0) -> None:
    lt = comp["localTransform"]
    lt["Orientation"] = _yaw_deg_to_quat(yaw_deg)
    lt["Position"]["x"]["Bits"] = _meters_to_bits(x)
    lt["Position"]["y"]["Bits"] = _meters_to_bits(y)
    lt["Position"]["z"]["Bits"] = _meters_to_bits(z)


def _set_scale(comp: dict[str, Any], sx: float, sy: float, sz: float) -> None:
    comp["visualScale"]["X"] = sx
    comp["visualScale"]["Y"] = sy
    comp["visualScale"]["Z"] = sz


def _set_mesh(comp: dict[str, Any], mesh_path: str, appearance: str = "default") -> None:
    comp["mesh"]["DepotPath"]["$value"] = mesh_path
    comp["meshAppearance"]["$value"] = appearance


def _make_mesh_comp(
    tmpl: dict[str, Any],
    cid: str,
    name: str,
    mesh_path: str,
    appearance: str = "default",
    pos: tuple[float, float, float] = (0.0, 0.0, 0.0),
    scale: tuple[float, float, float] = (1.0, 1.0, 1.0),
    yaw_deg: float = 0.0,
) -> dict[str, Any]:
    comp = copy.deepcopy(tmpl)
    comp["id"] = cid
    comp["name"]["$value"] = name
    _set_mesh(comp, mesh_path, appearance)
    _set_scale(comp, *scale)
    _set_pos_meters(comp, pos[0], pos[1], pos[2], yaw_deg=yaw_deg)
    return comp


def _make_light_comp(
    tmpl: dict[str, Any],
    cid: str,
    name: str,
    rgb: tuple[int, int, int],
    intensity: int,
    radius: float,
    pos: tuple[float, float, float],
    auto_hide: float = 90.0,
) -> dict[str, Any]:
    comp = copy.deepcopy(tmpl)
    comp["id"] = cid
    comp["name"]["$value"] = name
    comp["color"]["Red"] = rgb[0]
    comp["color"]["Green"] = rgb[1]
    comp["color"]["Blue"] = rgb[2]
    comp["color"]["Alpha"] = 255
    comp["intensity"] = intensity
    comp["radius"] = radius
    comp["autoHideDistance"] = auto_hide
    _set_pos_meters(comp, pos[0], pos[1], pos[2], yaw_deg=0.0)
    return comp


def _make_world_static_collider(
    name: str,
    cid: str,
    box_handle_id: str,
    filter_handle_id: str,
    half_extents: tuple[float, float, float],
    pos: tuple[float, float, float],
) -> tuple[dict[str, Any], dict[str, Any]]:
    chunk_col: dict[str, Any] = {
        "$type": "entColliderComponent",
        "colliders": [
            {
                "HandleId": box_handle_id,
                "Data": {
                    "$type": "physicsColliderBox",
                    "filterData": None,
                    "halfExtents": {
                        "$type": "Vector3",
                        "X": float(half_extents[0]),
                        "Y": float(half_extents[1]),
                        "Z": float(half_extents[2]),
                    },
                    "isImported": 0,
                    "isObstacle": 0,
                    "isQueryShapeOnly": 0,
                    "localToBody": {
                        "$type": "Transform",
                        "orientation": {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1},
                        "position": {"$type": "Vector4", "W": 0, "X": 0, "Y": 0, "Z": 0},
                    },
                    "material": {"$type": "CName", "$storage": "string", "$value": "None"},
                    "materialApperanceOverrides": [],
                    "tag": {"$type": "CName", "$storage": "string", "$value": "None"},
                    "volumeModifier": 1,
                },
            }
        ],
        "comOffset": {
            "$type": "Transform",
            "orientation": {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1},
            "position": {"$type": "Vector4", "W": 0, "X": 0, "Y": 0, "Z": 0},
        },
        "dynamicTrafficSetting": {"$type": "TrafficGenDynamicTrafficSetting", "impact": "Ignored"},
        "filterData": {
            "HandleId": filter_handle_id,
            "Data": {
                "$type": "physicsFilterData",
                "customFilterData": None,
                "preset": {"$type": "CName", "$storage": "string", "$value": "World Static"},
                "queryFilter": {"$type": "physicsQueryFilter", "mask1": "0", "mask2": "143769604"},
                "simulationFilter": {"$type": "physicsSimulationFilter", "mask1": "376836", "mask2": "5070"},
            },
        },
        "id": cid,
        "inertia": {"$type": "Vector3", "X": 1, "Y": 1, "Z": 1},
        "isEnabled": 1,
        "isReplicable": 0,
        "localTransform": {
            "$type": "WorldTransform",
            "Orientation": {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1},
            "Position": {
                "$type": "WorldPosition",
                "x": {"$type": "FixedPoint", "Bits": _meters_to_bits(pos[0])},
                "y": {"$type": "FixedPoint", "Bits": _meters_to_bits(pos[1])},
                "z": {"$type": "FixedPoint", "Bits": _meters_to_bits(pos[2])},
            },
        },
        "mass": 16000,
        "massOverride": -1,
        "name": {"$type": "CName", "$storage": "string", "$value": name},
        "parentTransform": None,
        "simulationType": "Kinematic",
        "startInactive": 0,
        "useCCD": 0,
        "volume": 0,
    }
    comp_col = copy.deepcopy(chunk_col)
    comp_col["colliders"] = [{"HandleRefId": box_handle_id}]
    comp_col["filterData"] = {"HandleRefId": filter_handle_id}
    return chunk_col, comp_col


def _build_ent_doc(
    base_tmpl: dict[str, Any],
    archive_file_name: str,
    chunk_comps: list[dict[str, Any]],
    root_comps: list[dict[str, Any]],
    meshes: list[str],
) -> dict[str, Any]:
    if len(root_comps) > 120:
        raise ValueError(
            f"{archive_file_name} has {len(root_comps)} components (> 120 safe limit; "
            "REDengine overflows its 192-component stack array at RVA 0x406714)."
        )
    doc = copy.deepcopy(base_tmpl)
    doc["Header"]["ArchiveFileName"] = archive_file_name
    root = doc["Data"]["RootChunk"]
    game_obj = copy.deepcopy(root["compiledData"]["Data"]["Chunks"][0])
    root["entity"]["HandleId"] = "999"

    cruid_dict: dict[str, str] = {"0": "0"}
    chunks: list[dict[str, Any]] = [game_obj]
    for idx, comp in enumerate(chunk_comps, start=1):
        cruid_dict[str(idx)] = str(comp["id"])
        chunks.append(copy.deepcopy(comp))

    pkg = root["compiledData"]["Data"]
    pkg["CruidDict"] = cruid_dict
    pkg["Chunks"] = chunks
    root["components"] = copy.deepcopy(root_comps)
    root["resolvedDependencies"] = [
        {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": m}, "Flags": "Soft"}
        for m in meshes
    ]
    return doc


ALLEY_ORIGIN: tuple[float, float, float] = (-1120.00, 1761.00, 680.00)
GRID_ORIGIN: tuple[float, float, float] = (-1120.00, 1930.00, -320.00)
DEEP_GRID_ORIGIN: tuple[float, float, float] = (-1120.00, 2060.00, -480.00)


def build_layout_placements() -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]]]:
    if OUT_SECTORS_DIR.exists():
        shutil.rmtree(OUT_SECTORS_DIR)

    # ------------------------------------------------------------------
    # 1. Callejón Central de Dársena Gris + Hotel Ataúd 44 (Z = 680.00 m)
    # ------------------------------------------------------------------
    grey_dock: list[dict[str, Any]] = []

    for cy in (1732.0, 1744.0, 1756.0, 1768.0, 1780.0, 1792.0):
        grey_dock.append(
            {
                "name": f"dc_alley_floor_{int(cy)}",
                "mesh": MESH_FLOOR_CAPSULE,
                "pos": (-1114.0, cy + 6.0, 679.90),
                "scale": (6.0, 6.0, 1.0),
                "auto_hide": 260.0,
            }
        )

    # Muro Oeste continuo (X=-1125.0) con puerta industrial real hacia «El Faro Roto» en Y=1759.0
    grey_dock.extend(
        [
            {"name": "dc_wall_w_s0", "mesh": MESH_IND_WALL_C, "pos": (-1125.0, 1725.5, 680.0), "scale": (1.0, 4.75, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_w_s1", "mesh": MESH_IND_WALL_C, "pos": (-1125.0, 1739.75, 680.0), "scale": (1.0, 4.75, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_w_mid", "mesh": MESH_IND_WALL_C, "pos": (-1125.0, 1754.0, 680.0), "scale": (1.0, 3.34, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_w_n0", "mesh": MESH_IND_WALL_C, "pos": (-1125.0, 1764.0, 680.0), "scale": (1.0, 5.58, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_w_n1", "mesh": MESH_IND_WALL_C, "pos": (-1125.0, 1780.74, 680.0), "scale": (1.0, 5.59, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            *_make_framed_door_items("dc_west_door", -1124.72, 1759.0, 680.0, -90.0),
            {"name": "dc_bar_door_panel", "mesh": MESH_TERMINAL_KITSCH, "appearance": "clean_a", "pos": (-1124.55, 1760.35, 680.0), "scale": (0.65, 0.65, 0.88), "yaw": -90.0},
            {"name": "dc_bar_entry_neon", "mesh": MESH_NEON_HOTEL_PODS, "appearance": "bright", "pos": (-1124.65, 1759.0, 683.40), "scale": (0.58, 0.58, 0.58), "yaw": 90.0},
        ]
    )

    # Muro Este continuo (X=-1115.0) con puerta industrial real hacia Callejón Trasero en Y=1773.25
    grey_dock.extend(
        [
            {"name": "dc_wall_e_s0", "mesh": MESH_IND_WALL_C, "pos": (-1115.0, 1725.5, 680.0), "scale": (1.0, 7.17, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_e_s1", "mesh": MESH_IND_WALL_C, "pos": (-1115.0, 1747.0, 680.0), "scale": (1.0, 7.17, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_e_mid", "mesh": MESH_IND_WALL_C, "pos": (-1115.0, 1768.5, 680.0), "scale": (1.0, 3.17, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            {"name": "dc_wall_e_n0", "mesh": MESH_IND_WALL_C, "pos": (-1115.0, 1778.0, 680.0), "scale": (1.0, 6.50, 3.0), "yaw": 0.0, "auto_hide": 260.0},
            *_make_framed_door_items("dc_east_door", -1115.28, 1773.25, 680.0, 90.0),
            {"name": "dc_clinic_entry_neon", "mesh": MESH_NEON_HOTEL_PODS, "appearance": "bright", "pos": (-1115.35, 1773.25, 683.40), "scale": (0.56, 0.56, 0.56), "yaw": -90.0},
        ]
    )

    # Cierres Sur/Norte y siluetas urbanas envolventes tras ambos muros del callejón
    grey_dock.extend(
        [
            {"name": "dc_wall_s_cap", "mesh": MESH_IND_WALL_C, "pos": (-1125.5, 1725.5, 680.0), "scale": (1.0, 4.0, 3.0), "yaw": -90.0, "auto_hide": 260.0},
            {"name": "dc_wall_n_cap", "mesh": MESH_IND_WALL_C, "pos": (-1125.5, 1797.5, 680.0), "scale": (1.0, 4.0, 3.0), "yaw": -90.0, "auto_hide": 260.0},
            {"name": "dc_bldg_w_south", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1131.0, 1732.0, 681.5), "scale": (1.2, 1.3, 1.8), "yaw": 90.0, "auto_hide": 320.0},
            {"name": "dc_bldg_w_mid", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1131.0, 1761.0, 681.5), "scale": (1.2, 1.3, 1.8), "yaw": 90.0, "auto_hide": 320.0},
            {"name": "dc_bldg_w_north", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1131.0, 1790.0, 681.5), "scale": (1.2, 1.3, 1.8), "yaw": 90.0, "auto_hide": 320.0},
            {"name": "dc_bldg_e_south1", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1109.5, 1734.0, 681.5), "scale": (1.2, 1.2, 1.8), "yaw": -90.0, "auto_hide": 320.0},
            {"name": "dc_bldg_e_south2", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1109.5, 1756.0, 681.5), "scale": (1.2, 1.2, 1.8), "yaw": -90.0, "auto_hide": 320.0},
            {"name": "dc_bldg_e_north1", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1109.5, 1780.0, 681.5), "scale": (1.2, 1.2, 1.8), "yaw": -90.0, "auto_hide": 320.0},
            {"name": "dc_bldg_n_cap", "mesh": MESH_JPN_CAPSULE_BLDG, "pos": (-1120.0, 1803.0, 681.5), "scale": (1.8, 1.3, 1.9), "yaw": 180.0, "auto_hide": 320.0},
        ]
    )

    # 4 Casetas acristaladas de cabinas públicas (Y=1744, 1756, 1766, 1780.5 en X=-1116.4)
    for b_idx, booth_y in enumerate((1744.0, 1756.0, 1766.0, 1780.5)):
        grey_dock.extend(
            [
                {"name": f"dc_booth_{b_idx}_win_n", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (-1115.40, booth_y + 0.90, 680.00), "scale": (0.85, 1.0, 0.95), "yaw": 0.0},
                {"name": f"dc_booth_{b_idx}_win_s", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (-1115.40, booth_y - 0.90, 680.00), "scale": (0.85, 1.0, 0.95), "yaw": 0.0},
                {"name": f"dc_booth_{b_idx}_roof", "mesh": MESH_ROOF_CAPSULE, "pos": (-1115.40, booth_y + 0.90, 683.40), "scale": (0.95, 0.95, 1.0), "yaw": 0.0},
            ]
        )

    # Hotel Cápsula «Ataúd 44» (Y=1786..1797, X=-1125..-1115)
    grey_dock.extend(
        [
            {"name": "dc_pod_front_l", "mesh": MESH_IND_WALL_C, "pos": (-1125.0, 1786.0, 680.0), "scale": (1.0, 1.28, 1.18), "yaw": -90.0},
            {"name": "dc_pod_front_r", "mesh": MESH_IND_WALL_C, "pos": (-1118.8, 1786.0, 680.0), "scale": (1.0, 1.28, 1.18), "yaw": -90.0},
            {"name": "dc_pod_lintel", "mesh": MESH_IND_WALL_C, "pos": (-1121.3, 1786.0, 682.55), "scale": (1.0, 0.88, 0.36), "yaw": -90.0},
            {"name": "dc_pod_roof", "mesh": MESH_ROOF_CAPSULE, "pos": (-1115.0, 1797.0, 683.55), "scale": (5.0, 5.5, 1.0), "yaw": 0.0},
            {"name": "dc_pod_neon_sign", "mesh": MESH_NEON_HOTEL_PODS, "appearance": "bright", "pos": (-1120.0, 1785.55, 684.85), "scale": (0.62, 0.62, 0.62), "yaw": 0.0},
            {"name": "dc_pod_bed", "mesh": MESH_POOR_BED, "pos": (-1123.10, 1789.80, 680.00), "scale": (0.88, 0.88, 0.88), "yaw": 90.0},
        ]
    )

    # ------------------------------------------------------------------
    # 2. Sector La Rejilla — Sala de Prueba 00 (Z = -320.00 m bajo Watson)
    # ------------------------------------------------------------------
    grid: list[dict[str, Any]] = [
        {
            "name": "dc_grid_deck_main",
            "mesh": MESH_CS_PLATFORM,
            "pos": (-1120.0, 1952.0, -320.00),
            "scale": (0.38, 1.30, 1.00),
            "auto_hide": 800.0,
            "bound_half": 80.0,
        },
        {"name": "dc_grid_distant_pyramid", "mesh": MESH_CS_PYRAMID, "pos": (-1120.0, 2240.0, -240.0), "scale": (0.45, 0.45, 0.45), "auto_hide": 1400.0, "bound_half": 400.0},
        {"name": "dc_grid_distant_frontier", "mesh": MESH_CS_FRONTIER, "pos": (-1120.0, 2320.0, -260.0), "scale": (0.50, 0.50, 0.50), "auto_hide": 1500.0, "bound_half": 500.0},
    ]

    # ------------------------------------------------------------------
    # 3. Acto IV Subzona 4A: La Rejilla Profunda (Z = -480.00 m bajo Watson)
    # ------------------------------------------------------------------
    deep_grid: list[dict[str, Any]] = [
        # Calzada monolítica sur/central (exact top Z = -480.00; X ∈ [-1131.85, -1108.26], Y ∈ [2015.58, 2064.00])
        {"name": "dc_dgrid_deck_south", "mesh": MESH_CS_PLATFORM, "pos": (-1120.0, 2064.0, -480.00), "scale": (0.64, 1.50, 1.00)},
        # Plaza norte del Portal de la Frontera (+1 cm para evitar Z-fighting y asentar Portal/Puerta 3; X ∈ [-1133.70, -1106.42], Y ∈ [2061.52, 2108.00])
        {"name": "dc_dgrid_deck_north", "mesh": MESH_CS_PLATFORM, "pos": (-1120.0, 2108.0, -479.99), "scale": (0.74, 1.44, 1.00)},
    ]
    deep_grid.extend(
        [
            # Monolitos de cobertura táctica en bahía de torretas Hielo Negro (Y=2048 & 2054)
            {"name": "dc_dgrid_cov_fl", "mesh": MESH_ROAD_BARRIER_B, "pos": (-1123.80, 2048.0, -480.00), "scale": (1.15, 1.15, 1.35), "yaw": 0.0},
            {"name": "dc_dgrid_cov_fr", "mesh": MESH_ROAD_BARRIER_B, "pos": (-1116.20, 2048.0, -480.00), "scale": (1.15, 1.15, 1.35), "yaw": 0.0},
            {"name": "dc_dgrid_cov_bl", "mesh": MESH_ROAD_BARRIER_B, "pos": (-1123.80, 2054.0, -480.00), "scale": (1.15, 1.15, 1.35), "yaw": 0.0},
            {"name": "dc_dgrid_cov_br", "mesh": MESH_ROAD_BARRIER_B, "pos": (-1116.20, 2054.0, -480.00), "scale": (1.15, 1.15, 1.35), "yaw": 0.0},
            # Pilares monolíticos laterales del datafort
            {"name": "dc_dgrid_pil_w1", "mesh": MESH_IND_WALL_C, "pos": (-1128.00, 2034.0, -480.20), "scale": (0.55, 0.55, 3.20), "yaw": 0.0},
            {"name": "dc_dgrid_pil_e1", "mesh": MESH_IND_WALL_C, "pos": (-1112.00, 2034.0, -480.20), "scale": (0.55, 0.55, 3.20), "yaw": 0.0},
            {"name": "dc_dgrid_pil_w2", "mesh": MESH_IND_WALL_C, "pos": (-1128.00, 2050.0, -480.20), "scale": (0.55, 0.55, 3.20), "yaw": 0.0},
            {"name": "dc_dgrid_pil_e2", "mesh": MESH_IND_WALL_C, "pos": (-1112.00, 2050.0, -480.20), "scale": (0.55, 0.55, 3.20), "yaw": 0.0},
            {"name": "dc_dgrid_pil_w3", "mesh": MESH_IND_WALL_C, "pos": (-1128.00, 2068.0, -480.20), "scale": (0.55, 0.55, 3.40), "yaw": 0.0},
            {"name": "dc_dgrid_pil_e3", "mesh": MESH_IND_WALL_C, "pos": (-1112.00, 2068.0, -480.20), "scale": (0.55, 0.55, 3.40), "yaw": 0.0},
            {"name": "dc_dgrid_pil_w4", "mesh": MESH_IND_WALL_C, "pos": (-1129.80, 2084.0, -480.20), "scale": (0.65, 0.65, 3.80), "yaw": 0.0},
            {"name": "dc_dgrid_pil_e4", "mesh": MESH_IND_WALL_C, "pos": (-1110.20, 2084.0, -480.20), "scale": (0.65, 0.65, 3.80), "yaw": 0.0},
            # Megaestructuras lejanas flotando en el vacío ciberespacial
            {"name": "dc_dgrid_sky_pyr_l", "mesh": MESH_CS_PYRAMID, "pos": (-1280.0, 2340.0, -390.0), "scale": (0.45, 0.45, 0.45)},
            {"name": "dc_dgrid_sky_pyr_c", "mesh": MESH_CS_PYRAMID, "pos": (-1120.0, 2410.0, -350.0), "scale": (0.60, 0.60, 0.60)},
            {"name": "dc_dgrid_sky_pyr_r", "mesh": MESH_CS_PYRAMID, "pos": (-960.0, 2340.0, -390.0), "scale": (0.45, 0.45, 0.45)},
            {"name": "dc_dgrid_sky_front", "mesh": MESH_CS_FRONTIER, "pos": (-1120.0, 2480.0, -380.0), "scale": (0.60, 0.60, 0.60)},
        ]
    )
    print(
        f"[OK] Placements prepared (alley={len(grey_dock)}, grid={len(grid)}, deep_grid={len(deep_grid)}); "
        "retired floating shells (west_bar/east_clinic) in favor of real Watson interiors."
    )
    return grey_dock, grid, deep_grid


def _assemble_sector_shell(
    base_tmpl: dict[str, Any],
    base_mesh_tmpl: dict[str, Any],
    base_light_tmpl: dict[str, Any],
    archive_file_name: str,
    origin: tuple[float, float, float],
    col_specs: list[tuple[str, str, str, str, tuple[float, float, float], tuple[float, float, float]]],
    light_specs: list[tuple[str, str, tuple[int, int, int], int, float, tuple[float, float, float], float]],
    mesh_items: list[dict[str, Any]],
    cid_base: int,
    out_path: Path,
) -> int:
    chunks: list[dict[str, Any]] = []
    roots: list[dict[str, Any]] = []
    for cname, cid, bh, fh, he, pos in col_specs:
        ch, rc = _make_world_static_collider(cname, cid, bh, fh, he, pos)
        chunks.append(ch)
        roots.append(rc)
    for lname, lid, rgb, inten, rad, lpos, ahide in light_specs:
        lt = _make_light_comp(base_light_tmpl, lid, lname, rgb, inten, rad, lpos, auto_hide=ahide)
        chunks.append(lt)
        roots.append(copy.deepcopy(lt))
    meshes: list[str] = []
    for idx, item in enumerate(mesh_items, start=1):
        wx, wy, wz = item["pos"]
        mc = _make_mesh_comp(
            base_mesh_tmpl,
            str(cid_base + idx),
            item["name"],
            item["mesh"],
            item.get("appearance", "default"),
            (wx - origin[0], wy - origin[1], wz - origin[2]),
            item.get("scale", (1.0, 1.0, 1.0)),
            yaw_deg=item.get("yaw", 0.0),
        )
        chunks.append(mc)
        roots.append(copy.deepcopy(mc))
        meshes.append(item["mesh"])
    doc = _build_ent_doc(base_tmpl, archive_file_name, chunks, roots, sorted(set(meshes)))
    out_path.write_text(json.dumps(doc, indent=2), encoding="utf-8")
    print(f"  [ENT] {out_path.name}: {len(roots)} components (limit <= 120)")
    return len(roots)


def build_entities(
    grey_dock: list[dict[str, Any]],
    grid: list[dict[str, Any]],
    deep_grid: list[dict[str, Any]],
) -> None:
    OUT_ENT_DIR.mkdir(parents=True, exist_ok=True)
    for retired in (
        "dc_west_bar_shell.ent.json",
        "dc_east_clinic_shell.ent.json",
        "dc_clinic_surgical_rig.ent.json",
    ):
        retired_path = OUT_ENT_DIR / retired
        if retired_path.exists():
            retired_path.unlink()

    case_tmpl = json.loads((HEIGUI_ENT_DIR / "heigui_dead_drop_case.ent.json").read_text(encoding="utf-8"))
    base_mesh_tmpl = case_tmpl["Data"]["RootChunk"]["components"][0]
    base_light_tmpl = case_tmpl["Data"]["RootChunk"]["components"][2]

    # 1. dc_alley_collider_shell.ent.json (Corredor cerrado de Dársena Gris + Ataúd 44)
    col_specs_alley = [
        ("dc_alley_floor_col", "9500000000000000101", "101", "201", (8.0, 40.0, 0.50), (0.0, 0.0, -0.50)),
        ("dc_alley_wall_w_col", "9500000000000000102", "102", "202", (0.40, 36.50, 2.50), (-4.80, 0.00, 2.25)),
        ("dc_alley_wall_e_col", "9500000000000000104", "104", "204", (0.40, 36.50, 2.50), (4.80, 0.00, 2.25)),
        ("dc_alley_wall_s_col", "9500000000000000106", "106", "206", (6.0, 0.40, 2.50), (0.0, -34.80, 2.25)),
        ("dc_alley_wall_n_col", "9500000000000000107", "107", "207", (6.0, 0.40, 2.50), (0.0, 34.80, 2.25)),
    ]
    alley_lights = [
        ("dc_alley_light_south", "9500000000000000111", (215, 165, 95), 220, 14.0, (0.0, -25.0, 4.2), 160.0),
        ("dc_alley_light_mid1", "9500000000000000112", (85, 195, 225), 200, 14.0, (0.0, -10.0, 4.2), 160.0),
        ("dc_alley_light_mid2", "9500000000000000113", (220, 150, 85), 200, 14.0, (0.0, 8.0, 4.2), 160.0),
        ("dc_alley_light_pod_entry", "9500000000000000114", (70, 240, 190), 230, 12.0, (0.0, 22.0, 3.5), 160.0),
        ("dc_alley_light_pod_room", "9500000000000000115", (110, 245, 130), 210, 10.0, (0.0, 30.5, 2.9), 160.0),
        ("dc_alley_light_west_door", "9500000000000000116", (255, 145, 55), 210, 8.0, (-4.10, -2.00, 2.85), 160.0),
        ("dc_alley_light_east_door", "9500000000000000117", (55, 225, 255), 210, 8.0, (4.10, 12.25, 2.85), 160.0),
    ]
    _assemble_sector_shell(
        case_tmpl, base_mesh_tmpl, base_light_tmpl,
        "dead_channel\\entities\\dc_alley_collider_shell.ent",
        ALLEY_ORIGIN, col_specs_alley, alley_lights, grey_dock,
        9500000000000010000, OUT_ENT_DIR / "dc_alley_collider_shell.ent.json",
    )

    # 2. dc_grid_collider_shell.ent.json (Z = -320.00 m)
    col_specs_grid = [
        ("dc_grid_floor_col", "9500000000000000201", "301", "401", (6.0, 18.0, 0.50), (0.0, 0.0, -0.50)),
        ("dc_grid_rail_w_col", "9500000000000000202", "302", "402", (0.35, 16.0, 1.80), (-4.10, 0.0, 1.60)),
        ("dc_grid_rail_e_col", "9500000000000000203", "303", "403", (0.35, 16.0, 1.80), (4.10, 0.0, 1.60)),
        ("dc_grid_rail_s_col", "9500000000000000204", "304", "404", (4.80, 0.35, 1.80), (0.0, -14.20, 1.60)),
        ("dc_grid_rail_n_col", "9500000000000000205", "305", "405", (4.80, 0.35, 1.80), (0.0, 14.20, 1.60)),
    ]
    grid_lights = [
        ("dc_grid_light_south", "9500000000000000211", (45, 240, 180), 240, 18.0, (0.0, -8.0, 3.6), 180.0),
        ("dc_grid_light_north", "9500000000000000212", (35, 220, 255), 260, 20.0, (0.0, 8.0, 4.2), 180.0),
    ]
    _assemble_sector_shell(
        case_tmpl, base_mesh_tmpl, base_light_tmpl,
        "dead_channel\\entities\\dc_grid_collider_shell.ent",
        GRID_ORIGIN, col_specs_grid, grid_lights, grid,
        9500000000000020000, OUT_ENT_DIR / "dc_grid_collider_shell.ent.json",
    )

    # 3. dc_deep_grid_shell.ent.json (Acto IV Subzona 4A, Z = -480.00 m)
    col_specs_deep_grid = [
        ("dc_dgrid_floor_col", "9500000000000002201", "501", "601", (10.50, 42.00, 0.50), (0.0, 2.0, -0.50)),
        ("dc_dgrid_rail_w_col", "9500000000000002202", "502", "602", (0.40, 28.00, 2.00), (-7.60, -10.0, 1.80)),
        ("dc_dgrid_rail_e_col", "9500000000000002203", "503", "603", (0.40, 28.00, 2.00), (7.60, -10.0, 1.80)),
        ("dc_dgrid_plaza_w_col", "9500000000000002204", "504", "604", (0.40, 14.00, 2.00), (-10.20, 30.0, 1.80)),
        ("dc_dgrid_plaza_e_col", "9500000000000002205", "505", "605", (0.40, 14.00, 2.00), (10.20, 30.0, 1.80)),
        ("dc_dgrid_cap_s_col", "9500000000000002206", "506", "606", (8.00, 0.40, 2.00), (0.0, -36.50, 1.80)),
        ("dc_dgrid_cap_n_col", "9500000000000002207", "507", "607", (10.50, 0.40, 2.00), (0.0, 41.50, 1.80)),
        ("dc_dgrid_cov_fl_col", "9500000000000002208", "508", "608", (1.15, 0.60, 1.05), (-3.80, -12.0, 1.05)),
        ("dc_dgrid_cov_fr_col", "9500000000000002209", "509", "609", (1.15, 0.60, 1.05), (3.80, -12.0, 1.05)),
        ("dc_dgrid_cov_bl_col", "9500000000000002210", "510", "610", (1.15, 0.60, 1.05), (-3.80, -6.0, 1.05)),
        ("dc_dgrid_cov_br_col", "9500000000000002211", "511", "611", (1.15, 0.60, 1.05), (3.80, -6.0, 1.05)),
    ]
    deep_grid_lights = [
        ("dc_dgrid_lt_south", "9500000000000002221", (45, 240, 180), 230, 18.0, (0.0, -30.0, 4.2), 200.0),
        ("dc_dgrid_lt_gate1", "9500000000000002222", (255, 45, 70), 220, 14.0, (0.0, -18.0, 4.0), 200.0),
        ("dc_dgrid_lt_turret", "9500000000000002223", (35, 220, 255), 240, 20.0, (0.0, -9.0, 5.0), 200.0),
        ("dc_dgrid_lt_gate2", "9500000000000002224", (255, 45, 70), 220, 14.0, (0.0, 2.0, 4.0), 200.0),
        ("dc_dgrid_lt_mid", "9500000000000002225", (65, 215, 245), 210, 16.0, (0.0, 11.0, 4.5), 200.0),
        ("dc_dgrid_lt_gate3", "9500000000000002226", (255, 45, 70), 230, 14.0, (0.0, 20.0, 4.0), 200.0),
        ("dc_dgrid_lt_plaza", "9500000000000002227", (190, 245, 255), 255, 22.0, (0.0, 31.0, 5.5), 220.0),
    ]
    _assemble_sector_shell(
        case_tmpl, base_mesh_tmpl, base_light_tmpl,
        "dead_channel\\entities\\dc_deep_grid_shell.ent",
        DEEP_GRID_ORIGIN, col_specs_deep_grid, deep_grid_lights, deep_grid,
        9500000000000030000, OUT_ENT_DIR / "dc_deep_grid_shell.ent.json",
    )

    # 4. dc_ash_bunker.ent.json (Búnker brutalista de 1984 con zócalo sólido y rampa escalonada en Orilla de Ceniza)
    bunker_col_specs = [
        ("dc_bunk_plinth_col", "9500000000000002301", "701", "801", (4.60, 4.10, 1.15), (0.0, 0.0, -1.15)),
        ("dc_bunk_wall_s_col", "9500000000000002302", "702", "802", (4.60, 0.35, 1.85), (0.0, -4.00, 1.80)),
        ("dc_bunk_wall_n_col", "9500000000000002303", "703", "803", (4.60, 0.35, 1.85), (0.0, 4.00, 1.80)),
        ("dc_bunk_wall_w_col", "9500000000000002304", "704", "804", (0.35, 4.10, 1.85), (-4.50, 0.00, 1.80)),
        ("dc_bunk_pier_se_col", "9500000000000002305", "705", "805", (0.35, 1.25, 1.85), (4.50, -2.80, 1.80)),
        ("dc_bunk_pier_ne_col", "9500000000000002306", "706", "806", (0.35, 1.25, 1.85), (4.50, 2.80, 1.80)),
        ("dc_bunk_step1_col", "9500000000000002307", "707", "807", (0.55, 1.85, 0.30), (4.95, 0.00, -0.45)),
        ("dc_bunk_step2_col", "9500000000000002308", "708", "808", (0.55, 1.85, 0.30), (5.65, 0.00, -0.75)),
        ("dc_bunk_step3_col", "9500000000000002309", "709", "809", (0.55, 1.85, 0.30), (6.35, 0.00, -1.05)),
    ]
    bunker_lights = [
        ("dc_bunk_lt_main", "9500000000000002321", (255, 185, 95), 210, 9.5, (0.0, 0.0, 3.05), 140.0),
        ("dc_bunk_lt_ocean", "9500000000000002322", (175, 225, 235), 145, 7.5, (-3.10, 0.0, 2.35), 140.0),
        ("dc_bunk_lt_door", "9500000000000002323", (255, 165, 70), 175, 7.0, (4.80, 0.0, 2.80), 140.0),
    ]
    bunker_meshes = [
        {"name": "dc_bunk_floor", "mesh": MESH_FLOOR_CAPSULE, "pos": (4.50, 4.00, -0.05), "scale": (4.50, 4.00, 1.0)},
        {"name": "dc_bunk_roof", "mesh": MESH_ROOF_CAPSULE, "pos": (4.50, 4.00, 3.60), "scale": (4.50, 4.00, 1.0)},
        # Muros principales + zócalos de cimentación (-2.20 m)
        {"name": "dc_bunk_wall_s", "mesh": MESH_IND_WALL_C, "pos": (-4.50, -4.00, 0.00), "scale": (1.0, 3.00, 1.20), "yaw": -90.0},
        {"name": "dc_bunk_skirt_s", "mesh": MESH_IND_WALL_C, "pos": (-4.50, -4.00, -2.20), "scale": (1.0, 3.00, 0.75), "yaw": -90.0},
        {"name": "dc_bunk_wall_n", "mesh": MESH_IND_WALL_C, "pos": (-4.50, 4.00, 0.00), "scale": (1.0, 3.00, 1.20), "yaw": -90.0},
        {"name": "dc_bunk_skirt_n", "mesh": MESH_IND_WALL_C, "pos": (-4.50, 4.00, -2.20), "scale": (1.0, 3.00, 0.75), "yaw": -90.0},
        # Muro Oeste (Oeste = mirador al océano con ventana panorámica horizontal)
        {"name": "dc_bunk_skirt_w", "mesh": MESH_IND_WALL_C, "pos": (-4.50, -4.00, -2.20), "scale": (1.0, 2.67, 0.75), "yaw": 0.0},
        {"name": "dc_bunk_pier_sw", "mesh": MESH_IND_WALL_C, "pos": (-4.50, -4.00, 0.00), "scale": (1.0, 0.80, 1.20), "yaw": 0.0},
        {"name": "dc_bunk_pier_nw", "mesh": MESH_IND_WALL_C, "pos": (-4.50, 1.60, 0.00), "scale": (1.0, 0.80, 1.20), "yaw": 0.0},
        {"name": "dc_bunk_sill_w", "mesh": MESH_IND_WALL_C, "pos": (-4.50, -1.60, 0.00), "scale": (1.0, 1.07, 0.35), "yaw": 0.0},
        {"name": "dc_bunk_lintel_w", "mesh": MESH_IND_WALL_C, "pos": (-4.50, -1.60, 2.65), "scale": (1.0, 1.07, 0.32), "yaw": 0.0},
        # Muro Este (Entrada amplia de 3.2 m hacia la orilla de Clara)
        {"name": "dc_bunk_skirt_e", "mesh": MESH_IND_WALL_C, "pos": (4.50, -4.00, -2.20), "scale": (1.0, 2.67, 0.75), "yaw": 0.0},
        {"name": "dc_bunk_pier_se", "mesh": MESH_IND_WALL_C, "pos": (4.50, -4.00, 0.00), "scale": (1.0, 0.80, 1.20), "yaw": 0.0},
        {"name": "dc_bunk_pier_ne", "mesh": MESH_IND_WALL_C, "pos": (4.50, 1.60, 0.00), "scale": (1.0, 0.80, 1.20), "yaw": 0.0},
        {"name": "dc_bunk_lintel_e", "mesh": MESH_IND_WALL_C, "pos": (4.50, -1.60, 2.75), "scale": (1.0, 1.07, 0.29), "yaw": 0.0},
        # Peldaños de hormigón de acceso (alineados con los colliders)
        {"name": "dc_bunk_step_vis1", "mesh": MESH_PACKING_CRATE_B, "pos": (4.95, 0.00, -0.75), "scale": (1.10, 3.20, 0.60), "yaw": 0.0},
        {"name": "dc_bunk_step_vis2", "mesh": MESH_PACKING_CRATE_B, "pos": (5.70, 0.00, -1.05), "scale": (1.10, 3.20, 0.60), "yaw": 0.0},
    ]
    _assemble_sector_shell(
        case_tmpl, base_mesh_tmpl, base_light_tmpl,
        "dead_channel\\entities\\dc_ash_bunker.ent",
        (0.0, 0.0, 0.0), bunker_col_specs, bunker_lights, bunker_meshes,
        9500000000000040000, OUT_ENT_DIR / "dc_ash_bunker.ent.json",
    )

    # 5. dc_black_ice_wall.ent.json (Barrera física de Hielo Negro en La Rejilla Profunda)
    ice_wall_cols = [
        ("dc_biw_wall_col", "9500000000000002401", "901", "1001", (7.40, 0.45, 2.60), (0.0, 0.0, 2.40)),
    ]
    ice_wall_lights = [
        ("dc_biw_red_l", "9500000000000002411", (255, 35, 65), 250, 9.0, (-3.20, -0.50, 2.10), 180.0),
        ("dc_biw_red_r", "9500000000000002412", (255, 35, 65), 250, 9.0, (3.20, -0.50, 2.10), 180.0),
    ]
    ice_wall_meshes = [
        {"name": "dc_biw_glass_1", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (-4.50, 0.0, 0.0), "scale": (1.50, 1.0, 1.25), "yaw": 0.0},
        {"name": "dc_biw_glass_2", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (-1.50, 0.0, 0.0), "scale": (1.50, 1.0, 1.25), "yaw": 0.0},
        {"name": "dc_biw_glass_3", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (1.50, 0.0, 0.0), "scale": (1.50, 1.0, 1.25), "yaw": 0.0},
        {"name": "dc_biw_glass_4", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (4.50, 0.0, 0.0), "scale": (1.50, 1.0, 1.25), "yaw": 0.0},
        {"name": "dc_biw_glass_5", "mesh": MESH_WINDOW_CAPSULE, "appearance": "clear_blue_glass", "pos": (7.20, 0.0, 0.0), "scale": (1.35, 1.0, 1.25), "yaw": 0.0},
        {"name": "dc_biw_pylon_l", "mesh": MESH_ANTENNA_NEOMIL, "pos": (-6.60, 0.0, 0.0), "scale": (1.1, 1.1, 1.25), "yaw": 0.0},
        {"name": "dc_biw_pylon_r", "mesh": MESH_ANTENNA_NEOMIL, "pos": (6.60, 0.0, 0.0), "scale": (1.1, 1.1, 1.25), "yaw": 0.0},
    ]
    _assemble_sector_shell(
        case_tmpl, base_mesh_tmpl, base_light_tmpl,
        "dead_channel\\entities\\dc_black_ice_wall.ent",
        (0.0, 0.0, 0.0), ice_wall_cols, ice_wall_lights, ice_wall_meshes,
        9500000000000050000, OUT_ENT_DIR / "dc_black_ice_wall.ent.json",
    )

    # Props individuales CR2W (Fase 0 + Acto I)
    props_specs: list[tuple[str, list[dict[str, Any]], list[str]]] = [
        (
            "dc_kabuki_sarcophagus.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000301", "dc_kab_tape_tower", MESH_SERVICE_COMPUTER, "red", (-0.50, 0.25, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000302", "dc_kab_console", MESH_TERMINAL_ENTROPY, "clean_a", (0.20, 0.0, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000303", "dc_kab_deck_base", MESH_CYBERDECK_BASE, "orange", (0.20, 0.0, 1.32), (1.35, 1.35, 1.35)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000304", "dc_kab_crt", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.20, -0.05, 1.54), (1.6, 1.6, 1.6), yaw_deg=90.0),
                _make_light_comp(base_light_tmpl, "9500000000000000305", "dc_kab_glow_amber", (255, 175, 55), 160, 4.5, (0.0, 0.0, 1.85)),
                _make_light_comp(base_light_tmpl, "9500000000000000306", "dc_kab_glow_green", (85, 255, 130), 120, 3.8, (0.2, 0.0, 1.55)),
            ],
            [MESH_SERVICE_COMPUTER, MESH_TERMINAL_ENTROPY, MESH_CYBERDECK_BASE, MESH_SCREEN_4X3],
        ),
        (
            "dc_payphone_unit.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000401", "dc_pay_pillar", MESH_ELEC_BOX_H, "black", (0.0, 0.0, 0.0), (0.85, 0.85, 1.55)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000402", "dc_pay_body", MESH_OLD_PHONE_BASE, "default", (0.0, -0.22, 1.38), (1.30, 1.30, 1.30), yaw_deg=180.0),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000403", "dc_pay_handset", MESH_OLD_PHONE_HANDSET, "default", (0.08, -0.24, 1.48), (1.30, 1.30, 1.30), yaw_deg=180.0),
                _make_light_comp(base_light_tmpl, "9500000000000000404", "dc_pay_booth_lamp", (175, 215, 255), 85, 3.2, (-0.1, 0.0, 2.75)),
            ],
            [MESH_ELEC_BOX_H, MESH_OLD_PHONE_BASE, MESH_OLD_PHONE_HANDSET],
        ),
        (
            "dc_payphone_ring_glow.ent",
            [
                _make_light_comp(base_light_tmpl, "9500000000000000501", "dc_pay_ring_red", (255, 40, 35), 240, 5.2, (-0.35, 0.0, 2.05)),
                _make_light_comp(base_light_tmpl, "9500000000000000502", "dc_pay_ring_amber", (255, 185, 55), 140, 3.5, (-0.25, 0.0, 1.45)),
            ],
            [],
        ),
        (
            "dc_crt_printer_desk.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000601", "dc_crt_desk_base", MESH_TERMINAL_NEOMIL, "clean_a", (0.0, 0.0, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000602", "dc_crt_green_screen", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.0, -0.05, 1.42), (2.2, 2.2, 2.2), yaw_deg=90.0),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000603", "dc_thermal_printer", MESH_ELEC_BOX_H, "black", (0.72, 0.0, 0.0), (0.85, 0.85, 0.92)),
                _make_light_comp(base_light_tmpl, "9500000000000000604", "dc_crt_phosphor_glow", (70, 255, 110), 175, 4.2, (0.0, -0.25, 1.55)),
            ],
            [MESH_TERMINAL_NEOMIL, MESH_SCREEN_4X3, MESH_ELEC_BOX_H],
        ),
        (
            "dc_hardwire_deck_station.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000701", "dc_deck_wall_rig", MESH_HARDWARE_TERMINAL, "default", (0.0, 0.0, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000702", "dc_deck_portable_base", MESH_CYBERDECK_BASE, "orange", (0.0, -0.30, 1.04), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000703", "dc_deck_portable_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.0, -0.30, 1.07), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000704", "dc_deck_rom_slot", MESH_SHARD, "default", (0.14, -0.28, 1.12), (1.35, 1.35, 1.35)),
                _make_light_comp(base_light_tmpl, "9500000000000000705", "dc_deck_cyan_glow", (40, 230, 255), 185, 4.5, (0.0, -0.30, 1.35)),
            ],
            [MESH_HARDWARE_TERMINAL, MESH_CYBERDECK_BASE, MESH_CYBERDECK_SCREEN, MESH_SHARD],
        ),
        (
            "dc_return_anchor_terminal.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000801", "dc_ret_tape_tower", MESH_SERVICE_COMPUTER, "red", (-0.46, 0.22, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000802", "dc_ret_terminal", MESH_TERMINAL_ENTROPY, "clean_a", (0.18, 0.0, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000803", "dc_ret_deck", MESH_CYBERDECK_BASE, "orange", (0.18, 0.0, 1.32), (1.35, 1.35, 1.35)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000804", "dc_ret_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.18, 0.0, 1.35), (1.35, 1.35, 1.35)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000805", "dc_ret_crt", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.18, -0.05, 1.54), (1.6, 1.6, 1.6), yaw_deg=90.0),
                _make_light_comp(base_light_tmpl, "9500000000000000806", "dc_ret_amber_beacon", (255, 180, 60), 190, 4.8, (0.0, 0.0, 1.85)),
                _make_light_comp(base_light_tmpl, "9500000000000000807", "dc_ret_green_glow", (85, 255, 130), 130, 3.8, (0.18, 0.0, 1.55)),
            ],
            [MESH_SERVICE_COMPUTER, MESH_TERMINAL_ENTROPY, MESH_CYBERDECK_BASE, MESH_CYBERDECK_SCREEN, MESH_SCREEN_4X3],
        ),
        (
            "dc_grid_ice_node.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000905", "dc_ice_plinth", MESH_ELEC_BOX_H, "black", (0.0, 0.0, -0.02), (3.40, 2.75, 0.55)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000901", "dc_ice_pylon", MESH_ANTENNA_NEOMIL, "default", (0.0, 0.0, 0.16), (1.0, 1.0, 0.90)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000000902", "dc_ice_core_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.0, 0.0, 1.38), (2.20, 2.20, 2.20)),
                _make_light_comp(base_light_tmpl, "9500000000000000903", "dc_ice_cyan_core", (35, 245, 255), 240, 6.0, (0.0, 0.0, 1.75)),
                _make_light_comp(base_light_tmpl, "9500000000000000904", "dc_ice_crimson_rim", (255, 55, 85), 140, 4.2, (0.0, 0.0, 1.15)),
            ],
            [MESH_ELEC_BOX_H, MESH_ANTENNA_NEOMIL, MESH_CYBERDECK_SCREEN],
        ),
        (
            "dc_alley_hardwire_box.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001001", "dc_ahb_box", MESH_ELEC_BOX_D, "black", (0.0, 0.0, 0.0), (0.85, 0.85, 0.92)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001002", "dc_ahb_deck", MESH_CYBERDECK_BASE, "orange", (0.0, 0.0, 1.08), (1.40, 1.40, 1.40)),
                _make_light_comp(base_light_tmpl, "9500000000000001003", "dc_ahb_cyan_glow", (40, 235, 255), 175, 4.5, (0.0, 0.0, 1.45)),
                _make_light_comp(base_light_tmpl, "9500000000000001004", "dc_ahb_amber_glow", (255, 170, 50), 140, 3.5, (0.0, 0.0, 1.15)),
            ],
            [MESH_ELEC_BOX_D, MESH_CYBERDECK_BASE],
        ),
        (
            "dc_alley_hv_capacitor.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001301", "dc_hv_tower", MESH_SERVICE_COMPUTER, "red", (0.0, 0.0, 0.0), (0.95, 0.95, 0.95)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001302", "dc_hv_box", MESH_ELEC_BOX_H, "yellow", (0.65, 0.0, 0.0), (1.0, 1.0, 1.05)),
                _make_light_comp(base_light_tmpl, "9500000000000001303", "dc_hv_arc_blue", (60, 210, 255), 255, 7.0, (0.0, 0.0, 1.85)),
                _make_light_comp(base_light_tmpl, "9500000000000001304", "dc_hv_warn_red", (255, 55, 45), 185, 5.0, (0.65, 0.0, 1.35)),
            ],
            [MESH_SERVICE_COMPUTER, MESH_ELEC_BOX_H],
        ),
        (
            "dc_clinic_electrode_console.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001501", "dc_cec_rig", MESH_HARDWARE_TERMINAL, "default", (0.0, 0.0, 0.0)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001502", "dc_cec_deck", MESH_CYBERDECK_BASE, "orange", (0.0, -0.30, 1.04), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001503", "dc_cec_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.0, -0.30, 1.07), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001504", "dc_cec_shard", MESH_SHARD, "default", (0.14, -0.28, 1.12), (1.35, 1.35, 1.35)),
                _make_light_comp(base_light_tmpl, "9500000000000001505", "dc_cec_cyan", (45, 240, 255), 195, 4.8, (0.0, -0.30, 1.45)),
            ],
            [MESH_HARDWARE_TERMINAL, MESH_CYBERDECK_BASE, MESH_CYBERDECK_SCREEN, MESH_SHARD],
        ),
        (
            "dc_door_transition_node.ent",
            [
                *[
                    _make_mesh_comp(
                        base_mesh_tmpl,
                        f"950000000000000{1601 + idx}",
                        f"dc_dtn_{suffix}",
                        mesh_path,
                        app,
                        lpos,
                        (1.0, 1.0, 1.0),
                        yaw_deg=lyaw,
                    )
                    for idx, (suffix, mesh_path, app, lpos, lyaw) in enumerate(DOOR_MESH_SPECS)
                ],
                _make_light_comp(base_light_tmpl, "9500000000000001611", "dc_dtn_amber", (255, 175, 55), 28, 2.8, (0.0, 0.35, 2.45)),
                _make_light_comp(base_light_tmpl, "9500000000000001612", "dc_dtn_cyan", (45, 235, 255), 22, 2.4, (-0.55, 0.28, 1.20)),
            ],
            sorted({mesh_path for _, mesh_path, _, _, _ in DOOR_MESH_SPECS}),
        ),
        (
            "dc_clinic_koga_sign.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001801", "dc_koga_sign_back", MESH_ELEC_BOX_H, "black", (0.00, 0.11, -0.28), (9.76, 0.65, 0.475)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001802", "dc_koga_let_k", MESH_LETTER_K, "moth_bar_red", (0.90, 0.235, -0.25), (2.15, 1.80, 1.85)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001803", "dc_koga_let_o", MESH_LETTER_O, "moth_bar_red", (0.30, 0.235, -0.25), (2.15, 1.80, 1.85)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001804", "dc_koga_let_g", MESH_LETTER_G, "moth_bar_red", (-0.30, 0.235, -0.25), (2.15, 1.80, 1.85)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001805", "dc_koga_let_a", MESH_LETTER_A, "moth_bar_red", (-0.90, 0.235, -0.25), (2.15, 1.80, 1.85)),
                _make_light_comp(base_light_tmpl, "9500000000000001806", "dc_koga_sign_glow", (255, 55, 85), 140, 3.2, (0.00, 0.48, 0.00)),
            ],
            [MESH_ELEC_BOX_H, MESH_LETTER_K, MESH_LETTER_O, MESH_LETTER_G, MESH_LETTER_A],
        ),
        (
            "dc_sensora_wiring_console.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001901", "dc_swc_rig", MESH_HARDWARE_TERMINAL, "default", (0.00, 0.00, 0.00)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001902", "dc_swc_deck", MESH_CYBERDECK_BASE, "orange", (0.00, -0.30, 1.04), (1.45, 1.45, 1.45)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001903", "dc_swc_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.00, -0.30, 1.07), (1.45, 1.45, 1.45)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000001904", "dc_swc_crt", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.00, -0.08, 1.46), (1.85, 1.85, 1.85), yaw_deg=90.0),
                _make_light_comp(base_light_tmpl, "9500000000000001905", "dc_swc_phosphor_glow", (75, 255, 130), 180, 4.4, (0.00, -0.30, 1.45)),
            ],
            [MESH_HARDWARE_TERMINAL, MESH_CYBERDECK_BASE, MESH_CYBERDECK_SCREEN, MESH_SCREEN_4X3],
        ),
        (
            "dc_hex_rom_pedestal.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002001", "dc_hrp_base", MESH_TERMINAL_NEOMIL, "clean_a", (0.00, 0.00, 0.00)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002002", "dc_hrp_pod", MESH_CYBERWARE_POD, "default", (0.00, -0.18, 1.02), (0.85, 0.85, 0.85)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002003", "dc_hrp_cartridge", MESH_SHARD, "default", (0.00, -0.18, 1.24), (1.65, 1.65, 1.65)),
                _make_light_comp(base_light_tmpl, "9500000000000002004", "dc_hrp_amber_glow", (255, 175, 55), 185, 4.8, (0.00, -0.18, 1.50)),
                _make_light_comp(base_light_tmpl, "9500000000000002005", "dc_hrp_cyan_cryo", (50, 235, 255), 145, 4.0, (0.00, 0.00, 1.05)),
            ],
            [MESH_TERMINAL_NEOMIL, MESH_CYBERWARE_POD, MESH_SHARD],
        ),
        (
            "dc_sensora_vault_deck.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002101", "dc_svd_tower", MESH_SERVICE_COMPUTER, "red", (0.00, 0.00, 0.00), (0.95, 0.95, 0.95)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002102", "dc_svd_deck", MESH_CYBERDECK_BASE, "orange", (0.00, -0.36, 1.06), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002103", "dc_svd_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.00, -0.36, 1.09), (1.50, 1.50, 1.50)),
                _make_light_comp(base_light_tmpl, "9500000000000002104", "dc_svd_cyan_glow", (50, 235, 255), 195, 4.8, (0.00, -0.35, 1.48)),
            ],
            [MESH_SERVICE_COMPUTER, MESH_CYBERDECK_BASE, MESH_CYBERDECK_SCREEN],
        ),
        (
            "dc_grid_core_portal.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002507", "dc_gcp_plinth_l", MESH_ELEC_BOX_H, "black", (-2.20, 0.00, -0.02), (4.00, 3.20, 0.70)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002508", "dc_gcp_plinth_r", MESH_ELEC_BOX_H, "black", (2.20, 0.00, -0.02), (4.00, 3.20, 0.70)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002509", "dc_gcp_sill", MESH_ELEC_BOX_H, "black", (0.00, 0.00, -0.02), (14.50, 2.20, 0.16)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002510", "dc_gcp_lintel", MESH_ELEC_BOX_H, "black", (0.00, 0.00, 3.50), (16.25, 2.40, 0.45)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002511", "dc_gcp_veil", MESH_WINDOW_CAPSULE, "clear_blue_glass", (2.20, 0.00, 0.00), (2.20, 1.00, 1.00)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002501", "dc_gcp_pylon_l", MESH_ANTENNA_NEOMIL, "default", (-2.20, 0.00, 0.20), (1.25, 1.25, 1.55)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002502", "dc_gcp_pylon_r", MESH_ANTENNA_NEOMIL, "default", (2.20, 0.00, 0.20), (1.25, 1.25, 1.55)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002504", "dc_gcp_pedestal", MESH_TERMINAL_NEOMIL, "clean_a", (0.00, -1.25, -0.02)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002503", "dc_gcp_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.00, -1.25, 1.33), (1.65, 1.65, 1.65)),
                _make_light_comp(base_light_tmpl, "9500000000000002505", "dc_gcp_cyan_core", (165, 245, 255), 255, 11.0, (0.00, -0.45, 2.10)),
                _make_light_comp(base_light_tmpl, "9500000000000002506", "dc_gcp_amber_rim", (255, 200, 120), 160, 6.5, (0.00, -1.25, 1.40)),
            ],
            [MESH_ELEC_BOX_H, MESH_WINDOW_CAPSULE, MESH_ANTENNA_NEOMIL, MESH_TERMINAL_NEOMIL, MESH_CYBERDECK_SCREEN],
        ),
        (
            "dc_core_switch_console.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002601", "dc_csc_rig", MESH_HARDWARE_TERMINAL, "default", (0.00, 0.00, 0.00)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002602", "dc_csc_tower", MESH_SERVICE_COMPUTER, "red", (-0.65, 0.15, 0.00)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002603", "dc_csc_deck", MESH_CYBERDECK_BASE, "orange", (0.00, -0.30, 1.04), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002604", "dc_csc_screen", MESH_CYBERDECK_SCREEN, "cyberspace", (0.00, -0.30, 1.07), (1.50, 1.50, 1.50)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002605", "dc_csc_crt", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.00, -0.05, 1.48), (2.00, 2.00, 2.00), yaw_deg=90.0),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002606", "dc_csc_wedge", MESH_SHARD, "default", (0.15, -0.28, 1.12), (1.45, 1.45, 1.45)),
                _make_light_comp(base_light_tmpl, "9500000000000002607", "dc_csc_amber", (255, 180, 70), 210, 5.5, (0.00, -0.25, 1.75)),
                _make_light_comp(base_light_tmpl, "9500000000000002608", "dc_csc_green", (75, 255, 145), 165, 4.5, (-0.30, -0.15, 1.35)),
            ],
            [MESH_HARDWARE_TERMINAL, MESH_SERVICE_COMPUTER, MESH_CYBERDECK_BASE, MESH_CYBERDECK_SCREEN, MESH_SCREEN_4X3, MESH_SHARD],
        ),
        (
            "dc_shore_beacon.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002701", "dc_sb_box", MESH_ELEC_BOX_D, "black", (0.00, 0.00, 0.00), (0.85, 0.85, 0.90)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002702", "dc_sb_mast", MESH_ANTENNA_NEOMIL, "default", (0.00, 0.00, 0.85), (0.80, 0.80, 0.85)),
                _make_light_comp(base_light_tmpl, "9500000000000002703", "dc_sb_warm_lamp", (255, 195, 120), 175, 7.5, (0.00, 0.00, 2.35), auto_hide=180.0),
            ],
            [MESH_ELEC_BOX_D, MESH_ANTENNA_NEOMIL],
        ),
        (
            "dc_orbital_bulkhead_cover.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002801", "dc_obc_wall", MESH_IND_WALL_C, "default", (-2.75, 0.00, 0.00), (1.25, 1.85, 1.45), yaw_deg=-90.0),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002802", "dc_obc_term", MESH_HARDWARE_TERMINAL, "default", (0.00, -0.35, 0.00), (1.00, 1.00, 1.00), yaw_deg=0.0),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002803", "dc_obc_screen", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.00, -0.44, 1.55), (2.20, 2.20, 2.20), yaw_deg=90.0),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002804", "dc_obc_pillar_l", MESH_ELEC_BOX_H, "black", (-1.65, -0.28, 0.00), (1.10, 0.85, 1.55)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002805", "dc_obc_pillar_r", MESH_ELEC_BOX_H, "black", (1.65, -0.28, 0.00), (1.10, 0.85, 1.55)),
                _make_light_comp(base_light_tmpl, "9500000000000002806", "dc_obc_accent", (185, 225, 240), 42, 4.8, (0.00, -0.85, 2.85)),
            ],
            [MESH_IND_WALL_C, MESH_HARDWARE_TERMINAL, MESH_SCREEN_4X3, MESH_ELEC_BOX_H],
        ),
        (
            "dc_sensora_pillar_cover.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002901", "dc_spc_locker", MESH_ELEC_BOX_H, "black", (0.00, 0.00, 0.00), (1.45, 1.65, 1.85)),
                _make_mesh_comp(base_mesh_tmpl, "9500000000000002902", "dc_spc_screen", MESH_SCREEN_4X3, "01_ultimate_4_3_hack_device_green", (0.00, -0.38, 1.68), (1.55, 1.55, 1.55), yaw_deg=90.0),
                _make_light_comp(base_light_tmpl, "9500000000000002903", "dc_spc_cyan", (45, 230, 255), 28, 3.2, (0.00, -0.60, 1.75)),
            ],
            [MESH_ELEC_BOX_H, MESH_SCREEN_4X3],
        ),
        (
            "dc_sensora_fascia_cover.ent",
            [
                _make_mesh_comp(base_mesh_tmpl, "9500000000000003001", "dc_sfc_beam", MESH_IND_WALL_C, "default", (-4.50, 0.00, 0.00), (0.85, 3.00, 0.65), yaw_deg=-90.0),
            ],
            [MESH_IND_WALL_C],
        ),
        (
            "dc_mercer_room_lamp.ent",
            [
                _make_light_comp(base_light_tmpl, "9500000000000003101", "dc_mrl_fill", (255, 210, 155), 95, 6.0, (0.00, 0.00, 0.00)),
            ],
            [],
        ),
    ]

    for fname, comps, deps in props_specs:
        doc = _build_ent_doc(case_tmpl, f"dead_channel\\entities\\{fname}", comps, comps, deps)
        (OUT_ENT_DIR / f"{fname}.json").write_text(json.dumps(doc, indent=2), encoding="utf-8")
        print(f"  [ENT] {fname}.json: {len(comps)} components")

    # 3. dc_sable_booth_table.ent.json (Kit de mesa ligero sobre la mesa real del reservado norte en «El Faro Roto»)
    booth_visual_comps: list[dict[str, Any]] = [
        _make_mesh_comp(base_mesh_tmpl, "9500000000000001705", "dc_booth_deck_base", MESH_CYBERDECK_BASE, "orange", (0.00, 0.14, 0.00), (1.15, 1.15, 1.15), yaw_deg=90.0),
        _make_mesh_comp(base_mesh_tmpl, "9500000000000001706", "dc_booth_deck_scr", MESH_CYBERDECK_SCREEN, "cyberspace", (0.00, 0.14, 0.02), (1.15, 1.15, 1.15), yaw_deg=90.0),
        _make_mesh_comp(base_mesh_tmpl, "9500000000000001707", "dc_booth_relay_shard", MESH_SHARD, "default", (-0.18, -0.04, 0.01), (1.35, 1.35, 1.35), yaw_deg=25.0),
        _make_light_comp(base_light_tmpl, "9500000000000001708", "dc_booth_warm_lamp", (255, 175, 75), 145, 3.8, (0.00, 0.00, 0.65)),
    ]
    booth_chunks = booth_visual_comps
    booth_roots = [copy.deepcopy(c) for c in booth_visual_comps]
    booth_deps = [
        MESH_CYBERDECK_BASE,
        MESH_CYBERDECK_SCREEN,
        MESH_SHARD,
    ]
    booth_doc = _build_ent_doc(
        case_tmpl,
        "dead_channel\\entities\\dc_sable_booth_table.ent",
        booth_chunks,
        booth_roots,
        sorted(set(booth_deps)),
    )
    (OUT_ENT_DIR / "dc_sable_booth_table.ent.json").write_text(json.dumps(booth_doc, indent=2), encoding="utf-8")
    print(f"  [ENT] dc_sable_booth_table.ent.json: {len(booth_roots)} components")

    print(f"[OK] {6 + len(props_specs)} CR2W entity templates generated -> {OUT_ENT_DIR}")


def main() -> None:
    grey_dock, grid, deep_grid = build_layout_placements()
    build_entities(grey_dock, grid, deep_grid)


if __name__ == "__main__":
    main()
