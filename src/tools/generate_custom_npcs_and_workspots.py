"""
Generates CR2W custom NPC appearances/entities and invisible workspot anchors for Canal Muerto / Dead Channel:

  wolvenkit_src/archive/dead_channel/characters/
    - dc_vasko.app.json + dc_vasko.ent.json
    - dc_sable.app.json + dc_sable.ent.json
    - dc_koga.app.json + dc_koga.ent.json
    - dc_mercer.app.json + dc_mercer.ent.json

  wolvenkit_src/archive/dead_channel/entities/
    - dc_ws_vasko_bar.ent.json
    - dc_ws_sable_booth.ent.json
    - dc_ws_koga_clinic.ent.json
    - dc_ws_mercer_idle.ent.json
    - dc_ws_player_ripper_chair.ent.json

All donors come 100% from Cyberpunk 2077 Base Game (2.x, 0 ep1, 0 external deps).
Every generated file is roundtrip-verified via WolvenKit.CLI convert deserialize + serialize.
"""

from __future__ import annotations

import copy
import json
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

MOD_ROOT = Path(__file__).resolve().parent.parent
WORKSPACE_ROOT = MOD_ROOT.parent.parent
WOLVENKIT_CLI = WORKSPACE_ROOT / "tools" / "sdk" / "wolvenkit_cli" / "WolvenKit.CLI.exe"
CP77_CONTENT_DIR = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\archive\pc\content")
GAMEDATA_ARC = CP77_CONTENT_DIR / "basegame_4_gamedata.archive"
APPEARANCE_ARC = CP77_CONTENT_DIR / "basegame_4_appearance.archive"
MEM_RES_ARC = CP77_CONTENT_DIR / "memoryresident_1_general.archive"

OUT_CHAR_DIR = MOD_ROOT / "wolvenkit_src" / "archive" / "dead_channel" / "characters"
OUT_ENT_DIR = MOD_ROOT / "wolvenkit_src" / "archive" / "dead_channel" / "entities"
OUT_WS_DIR = MOD_ROOT / "wolvenkit_src" / "archive" / "dead_channel" / "workspots"

CHAR_APPEARANCES = [
    ("dc_vasko", "dead_channel\\characters\\dc_vasko.app", "q105_yakuza_bartender.ent.json"),
    ("dc_sable", "dead_channel\\characters\\dc_sable.app", "q108_arasaka_agent_wa.ent.json"),
    ("dc_koga", "dead_channel\\characters\\dc_koga.app", "q105_yakuza_bartender.ent.json"),
    ("dc_mercer", "dead_channel\\characters\\dc_mercer.app", "q105_yakuza_bartender.ent.json"),
    ("dc_elena", "dead_channel\\characters\\dc_elena.app", "q108_arasaka_agent_wa.ent.json"),
    ("dc_clara", "dead_channel\\characters\\dc_clara.app", "q108_arasaka_agent_wa.ent.json"),
    ("dc_mnemos", "dead_channel\\characters\\dc_mnemos.app", "q105_yakuza_bartender.ent.json"),
    ("dc_kuro", "dead_channel\\characters\\dc_kuro.app", "q110_netwatch_agent.ent.json"),
]

WORKSPOT_ANCHORS = [
    (
        "dc_ws_vasko_bar.ent.json",
        "dead_channel\\workspots\\dc_npc_vasko_bar_loop.workspot",
        "961000000000000101",
    ),
    (
        "dc_ws_sable_booth.ent.json",
        "dead_channel\\workspots\\dc_npc_sable_booth_loop.workspot",
        "961000000000000102",
    ),
    (
        "dc_ws_koga_clinic.ent.json",
        "dead_channel\\workspots\\dc_npc_koga_clinic_loop.workspot",
        "961000000000000103",
    ),
    (
        "dc_ws_mercer_idle.ent.json",
        "dead_channel\\workspots\\dc_npc_arms_crossed_loop.workspot",
        "961000000000000104",
    ),
    (
        "dc_ws_player_ripper_chair.ent.json",
        "dead_channel\\workspots\\dc_player_ripper_chair_loop.workspot",
        "961000000000000105",
    ),
    (
        "dc_ws_sable_clinic.ent.json",
        "dead_channel\\workspots\\dc_npc_arms_crossed_loop.workspot",
        "961000000000000106",
    ),
    (
        "dc_ws_player_sable_booth.ent.json",
        "dead_channel\\workspots\\dc_player_booth_seat_loop.workspot",
        "961000000000000107",
    ),
    (
        "dc_ws_elena_villa.ent.json",
        "dead_channel\\workspots\\dc_npc_koga_clinic_loop.workspot",
        "961000000000000108",
    ),
    (
        "dc_ws_clara_shore.ent.json",
        "dead_channel\\workspots\\dc_npc_koga_clinic_loop.workspot",
        "961000000000000109",
    ),
    (
        "dc_ws_mnemos_bunker.ent.json",
        "dead_channel\\workspots\\dc_npc_koga_clinic_loop.workspot",
        "961000000000000110",
    ),
]


def _run_wkit(args: list[str]) -> str:
    res = subprocess.run(
        [str(WOLVENKIT_CLI), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    out = f"{res.stdout}\n{res.stderr}"
    if res.returncode != 0 or "[ 0: Error" in out or "Exception:" in out:
        raise RuntimeError(f"WolvenKit command failed: {' '.join(args)}\n{out}")
    return out


def _cname(val: str) -> dict[str, Any]:
    return {"$type": "CName", "$storage": "string", "$value": val}


def _zero_resref() -> dict[str, Any]:
    return {
        "DepotPath": {"$type": "ResourcePath", "$storage": "uint64", "$value": "0"},
        "Flags": "Soft",
    }


def _str_resref(path: str, flags: str = "Soft") -> dict[str, Any]:
    return {
        "DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": path},
        "Flags": flags,
    }


def _comp_name(comp: dict[str, Any]) -> str:
    n = comp.get("name")
    return n.get("$value", "") if isinstance(n, dict) else ""


def _comp_mesh_and_app(comp: dict[str, Any]) -> tuple[str, str]:
    m = comp.get("mesh")
    ma = comp.get("meshAppearance")
    m_path = m.get("DepotPath", {}).get("$value", "") if isinstance(m, dict) else ""
    if str(m_path) == "0":
        m_path = ""
    ma_name = ma.get("$value", "default") if isinstance(ma, dict) else "default"
    return str(m_path), str(ma_name)


def _find_appearance_chunk(app_doc: dict[str, Any], name: str) -> dict[str, Any]:
    for item in app_doc["Data"]["RootChunk"].get("appearances", []):
        ad = item.get("Data", {})
        if ad.get("name", {}).get("$value") == name:
            return ad
    raise KeyError(f"Appearance '{name}' not found")


def _extract_handle_defs(obj: Any, defs: dict[str, Any]) -> None:
    if isinstance(obj, dict):
        if "HandleId" in obj and "Data" in obj:
            defs[str(obj["HandleId"])] = copy.deepcopy(obj["Data"])
        for v in obj.values():
            _extract_handle_defs(v, defs)
    elif isinstance(obj, list):
        for v in obj:
            _extract_handle_defs(v, defs)


def _inline_handles(obj: Any, defs: dict[str, Any]) -> Any:
    if isinstance(obj, dict):
        if "HandleRefId" in obj:
            hid = str(obj["HandleRefId"])
            if hid not in defs:
                raise KeyError(f"Missing HandleRefId {hid}")
            return {"HandleId": hid, "Data": _inline_handles(copy.deepcopy(defs[hid]), defs)}
        if "HandleId" in obj and "Data" in obj:
            return {"HandleId": str(obj["HandleId"]), "Data": _inline_handles(copy.deepcopy(obj["Data"]), defs)}
        return {k: _inline_handles(v, defs) for k, v in obj.items()}
    if isinstance(obj, list):
        return [_inline_handles(v, defs) for v in obj]
    return copy.deepcopy(obj)


def _split_chunk_and_comp_handles(obj: Any, seen_ids: list[int]) -> tuple[Any, Any]:
    """Renumber all handles sequentially starting at 1 in chunk_obj, turning all handles in comp_obj into HandleRefId."""
    if isinstance(obj, dict):
        if "HandleId" in obj and "Data" in obj:
            next_id = str(seen_ids[0])
            seen_ids[0] += 1
            ch_data, cp_data = _split_chunk_and_comp_handles(obj["Data"], seen_ids)
            return {"HandleId": next_id, "Data": ch_data}, {"HandleRefId": next_id}
        ch_out: dict[str, Any] = {}
        cp_out: dict[str, Any] = {}
        for k, v in obj.items():
            ch_v, cp_v = _split_chunk_and_comp_handles(v, seen_ids)
            ch_out[k] = ch_v
            cp_out[k] = cp_v
        return ch_out, cp_out
    if isinstance(obj, list):
        ch_list: list[Any] = []
        cp_list: list[Any] = []
        for item in obj:
            ch_v, cp_v = _split_chunk_and_comp_handles(item, seen_ids)
            ch_list.append(ch_v)
            cp_list.append(cp_v)
        return ch_list, cp_list
    return copy.deepcopy(obj), copy.deepcopy(obj)


def _get_resolved_chunk_list(ad: dict[str, Any]) -> list[dict[str, Any]]:
    defs: dict[str, Any] = {}
    chunks = ad["compiledData"]["Data"]["Chunks"]
    _extract_handle_defs(chunks, defs)
    _extract_handle_defs(ad.get("components", []), defs)
    return [_inline_handles(c, defs) for c in chunks]


def _make_single_app_doc(
    template_app_doc: dict[str, Any],
    base_ad: dict[str, Any],
    chunk_list: list[dict[str, Any]],
    extra_id_seed: int = 960000000000000000,
    keep_proxy: bool = False,
) -> dict[str, Any]:
    doc = copy.deepcopy(template_app_doc)
    rc = doc["Data"]["RootChunk"]

    ad = copy.deepcopy(base_ad)
    ad["name"] = _cname("default")
    ad["cookedDataPathOverride"] = _zero_resref()
    if not keep_proxy:
        ad["proxyMesh"] = _zero_resref()
        ad["proxyMeshAppearance"] = _cname("None")

    # Ensure unique non-zero uint64 component ids & collect visual dependencies
    used_ids: set[str] = set()
    vc_deps: list[dict[str, Any]] = []
    proxy_meshes: set[str] = set()
    if isinstance(base_ad.get("proxyMesh"), dict):
        pm = base_ad["proxyMesh"].get("DepotPath", {}).get("$value", "")
        if pm and str(pm) != "0":
            proxy_meshes.add(str(pm).lower())

    normalized_in: list[dict[str, Any]] = []
    id_seq = extra_id_seed
    for idx, raw_comp in enumerate(chunk_list):
        c = copy.deepcopy(raw_comp)
        if not keep_proxy and _comp_name(c) == "AppearanceProxyMesh":
            continue
        cid = str(c.get("id", "0"))
        if cid in used_ids or cid == "0":
            id_seq += 1
            cid = str(id_seq)
        c["id"] = cid
        used_ids.add(cid)

        m_path, m_app = _comp_mesh_and_app(c)
        if m_path and _comp_name(c) != "AppearanceProxyMesh":
            vc_deps.append(
                {
                    "$type": "entVisualControllerDependency",
                    "appearanceName": _cname(m_app),
                    "componentName": _cname(_comp_name(c)),
                    "mesh": _str_resref(m_path, flags="Default"),
                }
            )
        normalized_in.append(c)

    # Update VisualController appearanceDependency across components before splitting handles
    for c in normalized_in:
        if c.get("$type") == "entVisualControllerComponent":
            c["appearanceDependency"] = copy.deepcopy(vc_deps)

    # Rebuild Chunks, components, and CruidDict cleanly
    handle_counter = [1]
    out_chunks: list[dict[str, Any]] = []
    out_comps: list[dict[str, Any]] = []
    cruid_dict: dict[str, str] = {}
    for idx, c in enumerate(normalized_in):
        ch_c, cp_c = _split_chunk_and_comp_handles(c, handle_counter)
        out_chunks.append(ch_c)
        out_comps.append(cp_c)
        cruid_dict[str(idx)] = str(c["id"])

    # Rebuild resolvedDependencies cleanly: preserve existing .anims deps (minus old proxy meshes), add active non-proxy meshes if any
    kept_deps: list[dict[str, Any]] = []
    seen_dep_paths: set[str] = set()
    for dep in base_ad.get("resolvedDependencies", []):
        dp = dep.get("DepotPath", {}).get("$value", "")
        if not dp or str(dp) == "0":
            continue
        dp_low = str(dp).lower()
        if not keep_proxy and ("\\proxy\\" in dp_low or dp_low in proxy_meshes):
            continue
        if dp_low not in seen_dep_paths:
            seen_dep_paths.add(dp_low)
            kept_deps.append(copy.deepcopy(dep))

    ad["components"] = out_comps
    ad["compiledData"] = {
        "BufferId": "0",
        "Flags": 0,
        "Type": "WolvenKit.RED4.Archive.Buffer.RedPackage, WolvenKit.RED4, Version=9.1.1.0, Culture=neutral, PublicKeyToken=null",
        "Data": {
            "Version": 4,
            "Sections": 7,
            "CruidIndex": -1,
            "CruidDict": cruid_dict,
            "Chunks": out_chunks,
        },
    }
    ad["resolvedDependencies"] = kept_deps

    rc["appearances"] = [{"HandleId": "0", "Data": ad}]
    # Re-index any top-level handles if other fields exist (standard character .app has only RootChunk appearances handle 0)
    return doc


def _build_ent_doc(base_ent_doc: dict[str, Any], app_depot_path: str) -> dict[str, Any]:
    doc = copy.deepcopy(base_ent_doc)
    rc = doc["Data"]["RootChunk"]
    rc["defaultAppearance"] = _cname("default")
    rc["appearances"] = [
        {
            "$type": "entTemplateAppearance",
            "appearanceName": _cname("default"),
            "appearanceResource": _str_resref(app_depot_path, flags="Soft"),
            "name": _cname("default"),
        }
    ]
    return doc


def _is_head_or_hair_or_hat_comp(comp: dict[str, Any]) -> bool:
    nm = _comp_name(comp).lower()
    if nm in ("AppearanceProxyMesh".lower(), "head8268"):
        return True
    prefixes = (
        "h0_",
        "he_",
        "ht_",
        "heb_",
        "hb_",
        "hx_",
        "hh_",
        "h1_",
    )
    return nm.startswith(prefixes)


def _find_comp_by_prefix(chunks: list[dict[str, Any]], prefixes: tuple[str, ...]) -> list[dict[str, Any]]:
    out = []
    for c in chunks:
        nm = _comp_name(c).lower()
        if any(nm.startswith(p.lower()) for p in prefixes):
            out.append(copy.deepcopy(c))
    return out


def _insert_before_visual_controller(base_list: list[dict[str, Any]], added: list[dict[str, Any]]) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    inserted = False
    for c in base_list:
        if not inserted and c.get("$type") == "entVisualControllerComponent":
            out.extend(copy.deepcopy(added))
            inserted = True
        out.append(c)
    if not inserted:
        out.extend(copy.deepcopy(added))
    return out


def _build_workspot_anchor_ent(
    chair_ent_doc: dict[str, Any],
    shutters_ent_doc: dict[str, Any],
    workspot_depot_path: str,
    comp_id: str,
) -> dict[str, Any]:
    doc = copy.deepcopy(chair_ent_doc)
    rc = doc["Data"]["RootChunk"]

    # Clean template WorkspotMapperComponent from q001_ripperdoc_chair
    mapper_tmpl = None
    for c in _get_resolved_chunk_list(
        {
            "compiledData": rc["compiledData"],
            "components": rc["components"],
        }
    ):
        if c.get("$type") == "WorkspotMapperComponent":
            mapper_tmpl = c
            break
    if mapper_tmpl is None:
        raise RuntimeError("WorkspotMapperComponent not found in q001_ripperdoc_chair.ent")

    # Extract workWorkspotResourceComponent template from workspots_shutters.ent
    ws_comp_tmpl = None
    for c in shutters_ent_doc["Data"]["RootChunk"]["components"]:
        if c.get("$type") == "workWorkspotResourceComponent":
            ws_comp_tmpl = copy.deepcopy(c)
            break
    if ws_comp_tmpl is None:
        raise RuntimeError("workWorkspotResourceComponent not found in workspots_shutters.ent")

    ws_comp_tmpl["id"] = comp_id
    ws_comp_tmpl["name"] = _cname("workspot")
    ws_comp_tmpl["isReplicable"] = 0
    ws_comp_tmpl["shouldCrouch"] = 0
    ws_comp_tmpl["syncSlotName"] = _cname("None")
    ws_comp_tmpl["parentTransform"] = None
    ws_comp_tmpl["localTransform"] = {
        "$type": "WorldTransform",
        "Orientation": {"$type": "Quaternion", "i": 0, "j": 0, "k": 0, "r": 1},
        "Position": {
            "$type": "WorldPosition",
            "x": {"$type": "FixedPoint", "Bits": 0},
            "y": {"$type": "FixedPoint", "Bits": 0},
            "z": {"$type": "FixedPoint", "Bits": 0},
        },
    }
    ws_comp_tmpl["workspotResource"] = {
        "DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": workspot_depot_path},
        "Flags": "Default",
    }

    mapper_comp = copy.deepcopy(mapper_tmpl)
    mapper_id = str(int(comp_id) + 1)
    mapper_comp["id"] = mapper_id

    # Rebuild gameObject + components with zero colliders / zero physics!
    root_game_obj = copy.deepcopy(rc["entity"]["Data"])
    root_game_obj["tags"] = {"$type": "redTagList", "tags": []}

    handle_counter = [0]
    ch_ws, cp_ws = _split_chunk_and_comp_handles(ws_comp_tmpl, handle_counter)
    ch_mp, cp_mp = _split_chunk_and_comp_handles(mapper_comp, handle_counter)
    ch_go, cp_go = _split_chunk_and_comp_handles(root_game_obj, handle_counter)

    rc["entity"] = {"HandleId": str(handle_counter[0]), "Data": cp_go}
    rc["components"] = [cp_ws, cp_mp]
    rc["compiledData"] = {
        "BufferId": "0",
        "Flags": 7471104,
        "Type": "WolvenKit.RED4.Archive.Buffer.RedPackage, WolvenKit.RED4, Version=9.1.1.0, Culture=neutral, PublicKeyToken=null",
        "Data": {
            "Version": 4,
            "Sections": 6,
            "CruidIndex": 0,
            "CruidDict": {
                "0": "0",
                "1": comp_id,
                "2": mapper_id,
            },
            "Chunks": [ch_go, ch_ws, ch_mp],
        },
    }
    rc["appearances"] = []
    rc["resolvedDependencies"] = [
        {
            "DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": workspot_depot_path},
            "Flags": "Default",
        }
    ]
    return doc


def _patch_workspot_loop(node: Any) -> None:
    if isinstance(node, dict):
        t = node.get("$type")
        if t == "workSequence":
            node["loopInfinitely"] = 1
            node["previousLoopInfinitely"] = 1
        elif t == "workPauseClip":
            node["timeMin"] = 120
            node["timeMax"] = 120
        for v in node.values():
            _patch_workspot_loop(v)
    elif isinstance(node, list):
        for item in node:
            _patch_workspot_loop(item)


def _write_looping_workspot(
    src_doc: dict[str, Any],
    out_filename: str,
    written_jsons: list[Path],
) -> None:
    ws_doc = copy.deepcopy(src_doc)
    wt = ws_doc["Data"]["RootChunk"]["workspotTree"]["Data"]
    wt["useTimeLimitForSequences"] = 0
    _patch_workspot_loop(wt["rootEntry"])
    out_path = OUT_WS_DIR / out_filename
    out_path.write_text(json.dumps(ws_doc, indent=2, ensure_ascii=False), encoding="utf-8")
    written_jsons.append(out_path)


def generate_all() -> None:
    if not WOLVENKIT_CLI.is_file():
        raise FileNotFoundError(f"WolvenKit.CLI.exe not found at {WOLVENKIT_CLI}")
    if not GAMEDATA_ARC.is_file() or not APPEARANCE_ARC.is_file() or not MEM_RES_ARC.is_file():
        raise FileNotFoundError(f"Cyberpunk 2077 archives not found in {CP77_CONTENT_DIR}")

    OUT_CHAR_DIR.mkdir(parents=True, exist_ok=True)
    OUT_ENT_DIR.mkdir(parents=True, exist_ok=True)
    OUT_WS_DIR.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="dc_npc_ws_gen_") as tmp:
        tmp_path = Path(tmp)
        raw_dir = tmp_path / "raw"
        json_dir = tmp_path / "json"
        roundtrip_dir = tmp_path / "rt"
        raw_dir.mkdir(parents=True, exist_ok=True)
        json_dir.mkdir(parents=True, exist_ok=True)
        roundtrip_dir.mkdir(parents=True, exist_ok=True)

        print("[1/4] Unbundling base-game character & workspot templates...")
        _run_wkit([
            "unbundle",
            str(GAMEDATA_ARC),
            "-o",
            str(raw_dir),
            "-r",
            r"(q105_yakuza_bartender\.ent|q108_arasaka_agent_wa\.ent|q110_netwatch_agent\.ent|q001_ripperdoc_chair\.ent|workspots_shutters\.ent)$",
        ])
        _run_wkit([
            "unbundle",
            str(APPEARANCE_ARC),
            "-o",
            str(raw_dir),
            "-r",
            r"(service__dining_ma\.app|corpo__arasaka_wa\.app|service__ripperdoc_ma\.app|corpo__netwatch_ma\.app|corpo__ncpd_ma\.app|citizen__arasaka_corpo_wa\.app|citizen__rich_wa\.app|citizen__arasaka_corpo_ma\.app|corpo__generic_ma\.app)$",
        ])
        _run_wkit([
            "unbundle",
            str(MEM_RES_ARC),
            "-o",
            str(raw_dir),
            "-r",
            r"(base\\workspots\\player\\netrunners_chair\\sit_ripper_chair_lean180__2h_on_sides__01\.workspot|base\\workspots\\player\\chair\\player__sit_chair_lean_back__sit_around__01\.workspot|base\\workspots\\bar\\ground\\generic__stand_glass__clean__01\.workspot|base\\workspots\\common\\chair\\generic__sit_chair_lean_back__think__01\.workspot|base\\workspots\\common\\ground\\generic__stand_ground__think__01\.workspot|base\\workspots\\common\\ground\\generic__stand_ground_arms_crossed__stand_around__02\.workspot)$",
        ])

        print("[2/4] Serializing donor CR2W assets to JSON...")
        extracted_files = sorted([p for p in raw_dir.rglob("*") if p.is_file()])
        for f in extracted_files:
            _run_wkit(["convert", "serialize", str(f), "-o", str(json_dir)])

        def load_json(filename: str) -> dict[str, Any]:
            p = json_dir / f"{filename}.json"
            return json.loads(p.read_text(encoding="utf-8"))

        dining_app = load_json("service__dining_ma.app")
        arasaka_wa_app = load_json("corpo__arasaka_wa.app")
        ripper_app = load_json("service__ripperdoc_ma.app")
        netwatch_app = load_json("corpo__netwatch_ma.app")
        ncpd_app = load_json("corpo__ncpd_ma.app")
        arasaka_cit_wa_app = load_json("citizen__arasaka_corpo_wa.app")
        rich_wa_app = load_json("citizen__rich_wa.app")
        arasaka_cit_ma_app = load_json("citizen__arasaka_corpo_ma.app")
        generic_ma_app = load_json("corpo__generic_ma.app")

        bartender_ent = load_json("q105_yakuza_bartender.ent")
        agent_wa_ent = load_json("q108_arasaka_agent_wa.ent")
        netwatch_agent_ent = load_json("q110_netwatch_agent.ent")
        chair_ent = load_json("q001_ripperdoc_chair.ent")
        shutters_ent = load_json("workspots_shutters.ent")

        print("[3/4] Assembling 8 unique custom NPCs (.app.json + .ent.json) & workspot anchors...")

        # 1. Vasko (veteran bartender: dark shirt + hip apron + silver cyber-forearm + mature face)
        ad_vasko_src = _find_appearance_chunk(dining_app, "waiter_poor_01")
        vasko_chunks = _get_resolved_chunk_list(ad_vasko_src)
        dc_vasko_app = _make_single_app_doc(
            dining_app,
            ad_vasko_src,
            vasko_chunks,
            extra_id_seed=960100000000000000,
            keep_proxy=False,
        )

        # 2. Sable (matte black jacket & boots without red livery + black bob + close2face mirror cyberware glasses)
        ad_sable_src = _find_appearance_chunk(arasaka_wa_app, "agent__lvl2_05")
        sable_chunks = []
        for c in _get_resolved_chunk_list(ad_sable_src):
            cn = _comp_name(c)
            if cn in ("h0_138_wa_a__arasaka_agent_visor", "AppearanceProxyMesh"):
                continue
            cc = copy.deepcopy(c)
            m_path = _comp_mesh_and_app(cc)[0].lower()
            if "t2_103_wa_jacket__agent.mesh" in m_path:
                cc["meshAppearance"] = _cname("arasaka_black")
            elif "l1_050_wa_pants__high_boots.mesh" in m_path:
                cc["meshAppearance"] = _cname("default")
            sable_chunks.append(cc)
        # Borrow an existing face-rigged head detail component from Sable or citizen__arasaka_corpo_wa to host close2face glasses cleanly
        sable_face_comp_tmpl = None
        for c in _get_resolved_chunk_list(ad_sable_src):
            if _comp_name(c) == "h0_138_wa_a__arasaka_agent_cyberware_face":
                sable_face_comp_tmpl = copy.deepcopy(c)
                break
        if sable_face_comp_tmpl is None:
            for c in _get_resolved_chunk_list(ad_sable_src):
                if _comp_name(c).startswith("h0_"):
                    sable_face_comp_tmpl = copy.deepcopy(c)
                    break
        if sable_face_comp_tmpl is None:
            raise RuntimeError("Could not find face-rigged template component for Sable glasses")

        sable_glasses = copy.deepcopy(sable_face_comp_tmpl)
        sable_glasses["$type"] = "entSkinnedMeshComponent"
        sable_glasses["id"] = "960200000000000101"
        sable_glasses["name"] = _cname("h1_074_wa_sable_mirror_glasses")
        sable_glasses["chunkMask"] = "18446744073709551615"
        sable_glasses["mesh"] = _str_resref(
            "base\\characters\\garment\\corp_arasaka\\head\\h1_074_cyberware__glasses\\h1_074_wa_cyberware__glasses_close2face.mesh",
            flags="Default",
        )
        sable_glasses["meshAppearance"] = _cname("white")
        sable_chunks = _insert_before_visual_controller(sable_chunks, [sable_glasses])
        dc_sable_app = _make_single_app_doc(
            arasaka_wa_app,
            ad_sable_src,
            sable_chunks,
            extra_id_seed=960200000000000200,
            keep_proxy=False,
        )

        # 3. Dr. Koga (dark Arasaka lab coat + surgical gloves + stethoscope + older Asian head h0_016 + black coroner specs)
        ad_koga_body_src = _find_appearance_chunk(ripper_app, "_std_arr_ripperdoc_01")
        ad_koga_head_src = _find_appearance_chunk(ripper_app, "ripperdoc_01")
        ad_coroner_src = _find_appearance_chunk(ncpd_app, "investigator__lvl3_03")

        koga_body_chunks = [
            c
            for c in _get_resolved_chunk_list(ad_koga_body_src)
            if not _is_head_or_hair_or_hat_comp(c)
        ]
        # Ensure matching skin tone 02_ca_limestone on torso/body mesh
        for c in koga_body_chunks:
            if "t0_000_ma_base__full.mesh" in _comp_mesh_and_app(c)[0]:
                c["meshAppearance"] = _cname("02_ca_limestone")

        koga_head_parts = [
            c
            for c in _get_resolved_chunk_list(ad_koga_head_src)
            if _comp_name(c) in (
                "he_016_ma_a__older",
                "ht_016_ma_a__older",
                "h0_016_ma_a__older4261",
                "heb_006_ma_c__middle",
                "hh_073_ma__nomad_018123",
                "head8268",
            )
        ]
        coroner_specs = _find_comp_by_prefix(_get_resolved_chunk_list(ad_coroner_src), ("h1_010_ma_specs__coroner",))
        if not coroner_specs:
            raise RuntimeError("h1_010_ma_specs__coroner not found in investigator__lvl3_03")
        coroner_specs[0]["meshAppearance"] = _cname("black")
        coroner_specs[0]["id"] = "960300000000000101"

        koga_chunks = _insert_before_visual_controller(koga_body_chunks, [*koga_head_parts, *coroner_specs])
        dc_koga_app = _make_single_app_doc(
            ripper_app,
            ad_koga_body_src,
            koga_chunks,
            extra_id_seed=960300000000000200,
            keep_proxy=False,
        )

        # 4. Coronel Mercer (NetWatch dark long coat + collar shirt + mature face h0_013 + gray_gunmetal hair hh_074)
        ad_mercer_body_src = _find_appearance_chunk(netwatch_app, "agent_lvl2_01")
        ad_mercer_head_src = _find_appearance_chunk(ripper_app, "_std_rcr_ripperdoc_01")
        ad_mercer_hair_src = _find_appearance_chunk(ripper_app, "ripperdoc_02")

        mercer_body_chunks = [
            c
            for c in _get_resolved_chunk_list(ad_mercer_body_src)
            if not _is_head_or_hair_or_hat_comp(c)
        ]
        mercer_head_parts = [
            c
            for c in _get_resolved_chunk_list(ad_mercer_head_src)
            if _comp_name(c) in (
                "he_013_ma_c__older",
                "ht_013_ma_c__older",
                "h0_013_ma_c__older2949",
                "heb_013_ma_c__older",
            )
        ]
        mercer_hair_parts = _find_comp_by_prefix(
            _get_resolved_chunk_list(ad_mercer_hair_src),
            ("hh_074_ma__henry",),
        )
        mercer_chunks = _insert_before_visual_controller(mercer_body_chunks, [*mercer_head_parts, *mercer_hair_parts])
        dc_mercer_app = _make_single_app_doc(
            netwatch_app,
            ad_mercer_body_src,
            mercer_chunks,
            extra_id_seed=960400000000000200,
            keep_proxy=False,
        )

        # 5. Tercera Elena Vane-Kuroda (chaqueta marfil Arasaka + falda oro puro + tacones dorados + joyería aristocrática)
        ad_elena_src = _find_appearance_chunk(arasaka_cit_wa_app, "corporate_03_5")
        elena_chunks = _get_resolved_chunk_list(ad_elena_src)
        dc_elena_app = _make_single_app_doc(
            arasaka_cit_wa_app,
            ad_elena_src,
            elena_chunks,
            extra_id_seed=960500000000000200,
            keep_proxy=False,
        )

        # 6. Clara (suéter oscuro cálido de punto + bob suave platino + rostro cálido 1984 en La Orilla de Ceniza)
        ad_clara_src = _find_appearance_chunk(rich_wa_app, "rich_02")
        clara_chunks = [
            c
            for c in _get_resolved_chunk_list(ad_clara_src)
            if "_dec_blood" not in _comp_name(c).lower() and "_dec_damage" not in _comp_name(c).lower()
        ]
        dc_clara_app = _make_single_app_doc(
            rich_wa_app,
            ad_clara_src,
            clara_chunks,
            extra_id_seed=960600000000000200,
            keep_proxy=False,
        )

        # 7. Mnemos (traje cerrado plateado minimalista + rostro pálido atemporal en el búnker de la Orilla de Ceniza)
        ad_mnemos_src = _find_appearance_chunk(arasaka_cit_ma_app, "corporate_03")
        mnemos_chunks = [
            c
            for c in _get_resolved_chunk_list(ad_mnemos_src)
            if "_dec_blood" not in _comp_name(c).lower() and "_dec_damage" not in _comp_name(c).lower()
        ]
        dc_mnemos_app = _make_single_app_doc(
            arasaka_cit_ma_app,
            ad_mnemos_src,
            mnemos_chunks,
            extra_id_seed=960700000000000200,
            keep_proxy=False,
        )

        # 8. Kuro (black-masked tactical cyber-assassin without Arasaka decals)
        ad_kuro_src = _find_appearance_chunk(generic_ma_app, "black_masked__lvl3_01")
        kuro_chunks = [
            c
            for c in _get_resolved_chunk_list(ad_kuro_src)
            if _comp_name(c) not in ("t2_121_ma_jacket__ninja_torso_no_h_dec_arasaka", "AppearanceProxyMesh")
            and "_dec_blood" not in _comp_name(c).lower()
            and "_dec_damage" not in _comp_name(c).lower()
        ]
        dc_kuro_app = _make_single_app_doc(
            generic_ma_app,
            ad_kuro_src,
            kuro_chunks,
            extra_id_seed=960800000000000200,
            keep_proxy=False,
        )

        app_outputs = {
            "dc_vasko": (dc_vasko_app, bartender_ent),
            "dc_sable": (dc_sable_app, agent_wa_ent),
            "dc_koga": (dc_koga_app, bartender_ent),
            "dc_mercer": (dc_mercer_app, bartender_ent),
            "dc_elena": (dc_elena_app, agent_wa_ent),
            "dc_clara": (dc_clara_app, agent_wa_ent),
            "dc_mnemos": (dc_mnemos_app, bartender_ent),
            "dc_kuro": (dc_kuro_app, netwatch_agent_ent),
        }

        written_jsons: list[Path] = []
        for slug, app_depot, _ in CHAR_APPEARANCES:
            app_doc, ent_tmpl = app_outputs[slug]
            ent_doc = _build_ent_doc(ent_tmpl, app_depot)
            app_out = OUT_CHAR_DIR / f"{slug}.app.json"
            ent_out = OUT_CHAR_DIR / f"{slug}.ent.json"
            app_out.write_text(json.dumps(app_doc, indent=2, ensure_ascii=False), encoding="utf-8")
            ent_out.write_text(json.dumps(ent_doc, indent=2, ensure_ascii=False), encoding="utf-8")
            written_jsons.extend([app_out, ent_out])

        for ent_filename, ws_depot, cid in WORKSPOT_ANCHORS:
            ws_ent_doc = _build_workspot_anchor_ent(chair_ent, shutters_ent, ws_depot, cid)
            ent_out = OUT_ENT_DIR / ent_filename
            ent_out.write_text(json.dumps(ws_ent_doc, indent=2, ensure_ascii=False), encoding="utf-8")
            written_jsons.append(ent_out)

        _write_looping_workspot(
            load_json("sit_ripper_chair_lean180__2h_on_sides__01.workspot"),
            "dc_player_ripper_chair_loop.workspot.json",
            written_jsons,
        )
        _write_looping_workspot(
            load_json("player__sit_chair_lean_back__sit_around__01.workspot"),
            "dc_player_booth_seat_loop.workspot.json",
            written_jsons,
        )
        _write_looping_workspot(
            load_json("generic__stand_glass__clean__01.workspot"),
            "dc_npc_vasko_bar_loop.workspot.json",
            written_jsons,
        )
        _write_looping_workspot(
            load_json("generic__sit_chair_lean_back__think__01.workspot"),
            "dc_npc_sable_booth_loop.workspot.json",
            written_jsons,
        )
        _write_looping_workspot(
            load_json("generic__stand_ground__think__01.workspot"),
            "dc_npc_koga_clinic_loop.workspot.json",
            written_jsons,
        )
        _write_looping_workspot(
            load_json("generic__stand_ground_arms_crossed__stand_around__02.workspot"),
            "dc_npc_arms_crossed_loop.workspot.json",
            written_jsons,
        )

        print(f"[4/4] Verifying CR2W roundtrip deserialize+serialize on {len(written_jsons)} files...")
        for src_json in written_jsons:
            bin_name = src_json.name[:-5]  # strip .json
            _run_wkit(["convert", "deserialize", str(src_json), "-o", str(roundtrip_dir)])
            bin_path = roundtrip_dir / bin_name
            if not bin_path.is_file() or bin_path.stat().st_size < 32:
                raise RuntimeError(f"Deserialized binary missing/empty for {src_json.name}")
            _run_wkit(["convert", "serialize", str(bin_path), "-o", str(roundtrip_dir)])
            rt_json = roundtrip_dir / src_json.name
            if not rt_json.is_file():
                raise RuntimeError(f"Roundtrip serialize failed for {src_json.name}")
            # Sanity-check non-empty Chunks / appearances / workspot loop preserved
            rt_data = json.loads(rt_json.read_text(encoding="utf-8"))
            if src_json.name.endswith(".app.json"):
                rt_apps = rt_data["Data"]["RootChunk"].get("appearances", [])
                if len(rt_apps) != 1:
                    raise RuntimeError(f"{src_json.name} expected 1 appearance, got {len(rt_apps)}")
                ad = rt_apps[0]["Data"]
                print(
                    f"  [OK] {src_json.name}: comps={len(ad.get('components', []))} "
                    f"chunks={len(ad['compiledData']['Data']['Chunks'])} size={bin_path.stat().st_size}B"
                )
            elif src_json.name.endswith(".workspot.json"):
                rt_wt = rt_data["Data"]["RootChunk"]["workspotTree"]["Data"]
                root_seq = rt_wt["rootEntry"]["Data"]
                if root_seq.get("$type") == "workSequence" and root_seq.get("loopInfinitely") != 1:
                    raise RuntimeError(f"{src_json.name} loopInfinitely != 1 after roundtrip")
                if rt_wt.get("useTimeLimitForSequences") != 0:
                    raise RuntimeError(f"{src_json.name} useTimeLimitForSequences != 0 after roundtrip")
                print(
                    f"  [OK] {src_json.name}: rigs={len(rt_wt.get('finalAnimsets', []))} "
                    f"loop={root_seq.get('loopInfinitely')} size={bin_path.stat().st_size}B"
                )
            else:
                rt_rc = rt_data["Data"]["RootChunk"]
                print(
                    f"  [OK] {src_json.name}: comps={len(rt_rc.get('components', []))} "
                    f"apps={len(rt_rc.get('appearances', []))} size={bin_path.stat().st_size}B"
                )


if __name__ == "__main__":
    try:
        generate_all()
        print("[DONE] All custom NPC appearances/entities & workspot anchors verified.")
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        sys.exit(1)
