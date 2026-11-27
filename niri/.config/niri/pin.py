#!/usr/bin/env python3
"""pin — janela flutuante fixada em todos os workspaces, igual ao `pin` do Hyprland.

Uso: pin.py toggle|devolver|foco  (binds Super+Y / Super+Shift+Y / Super+Ctrl+Y)

toggle fixa/solta a janela focada. A janela fixada chega nos outros workspaces SEM
foco (o foco fica no que você estava usando), então: foco foca a fixada do
workspace atual (pra redimensionar, soltar) e devolver solta ela e a põe de volta
no layout em colunas, sem precisar focar antes.

O niri não tem janela fixa: toda janela pertence a um workspace. Então o toggle
marca a janela focada (flutuante, se ainda não for) e sobe um daemon que escuta o
event-stream: toda vez que outro workspace do mesmo monitor fica ativo, a janela
marcada é levada pra ele, no mesmo ponto da tela. O daemon sai sozinho quando
não sobra janela fixada. O scratchpad (scratch.py) é ignorado de propósito.
"""

from __future__ import annotations

import fcntl
import json
import os
import subprocess
import sys

RUN = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
STATE = os.path.join(RUN, "niri-pin.json")
LOCK = os.path.join(RUN, "niri-pin.lock")
SCRATCH = os.path.join(RUN, "niri-scratch.json")


def plan_moves(pinned: set[int], windows: dict[int, dict], workspaces: dict[int, dict],
               activated: int, skip_ws: int | None) -> list[tuple[int, int, list[float] | None]]:
    """[(id da janela, índice do workspace destino, posição guardada)] pro workspace ativado."""
    dest = workspaces.get(activated)
    if dest is None or activated == skip_ws:
        return []
    moves = []
    for wid in sorted(pinned):
        w = windows.get(wid)
        if not w or w.get("workspace_id") in (None, activated):
            continue
        src = workspaces.get(w["workspace_id"])
        if src is None or src["output"] != dest["output"]:
            continue
        moves.append((wid, dest["idx"], (w.get("layout") or {}).get("tile_pos_in_workspace_view")))
    return moves


def prune(pinned: set[int], windows: dict[int, dict]) -> set[int]:
    """Tira os ids de janelas que fecharam. Espelho ainda vazio (daemon recém-subido,
    WindowsChanged não chegou) não prova nada: mantém tudo."""
    return pinned & set(windows) if windows else pinned


def apply_event(windows: dict[int, dict], workspaces: dict[int, dict], event: dict) -> int | None:
    """Atualiza o espelho do niri. Devolve o id do workspace se foi um WorkspaceActivated."""
    if "WindowsChanged" in event:
        windows.clear()
        windows.update({w["id"]: w for w in event["WindowsChanged"]["windows"]})
    elif "WindowOpenedOrChanged" in event:
        w = event["WindowOpenedOrChanged"]["window"]
        windows[w["id"]] = w
    elif "WindowClosed" in event:
        windows.pop(event["WindowClosed"]["id"], None)
    elif "WindowLayoutsChanged" in event:
        for wid, layout in event["WindowLayoutsChanged"]["changes"]:
            if wid in windows:
                windows[wid]["layout"] = layout
    elif "WorkspacesChanged" in event:
        workspaces.clear()
        workspaces.update({w["id"]: w for w in event["WorkspacesChanged"]["workspaces"]})
    elif "WorkspaceActivated" in event:
        return event["WorkspaceActivated"]["id"]
    return None


def niri(*args: str) -> str:
    return subprocess.run(["niri", "msg", *args], capture_output=True, text=True).stdout


def load(path: str) -> dict:
    try:
        with open(path) as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def pinned_ids() -> set[int]:
    return set(load(STATE).get("ids", []))


def save_ids(ids: set[int]) -> None:
    with open(STATE, "w") as f:
        json.dump({"ids": sorted(ids)}, f)


def daemon() -> int:
    lock = open(LOCK, "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0  # já tem um daemon
    windows: dict[int, dict] = {}
    workspaces: dict[int, dict] = {}
    proc = subprocess.Popen(["niri", "msg", "-j", "event-stream"], stdout=subprocess.PIPE, text=True)
    for line in proc.stdout:
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        activated = apply_event(windows, workspaces, event)
        current = pinned_ids()
        pinned = prune(current, windows)
        if pinned != current:
            save_ids(pinned)
        if not pinned and windows:
            proc.terminate()
            return 0
        if activated is None:
            continue
        for wid, idx, pos in plan_moves(pinned, windows, workspaces, activated,
                                        load(SCRATCH).get("ws")):
            niri("action", "move-window-to-workspace", "--window-id", str(wid),
                 "--focus", "false", str(idx))
            if pos:
                niri("action", "move-floating-window", "--id", str(wid),
                     "-x", str(round(pos[0])), "-y", str(round(pos[1])))
    return proc.wait()


def toggle() -> int:
    win = json.loads(niri("-j", "focused-window") or "null")
    if not win:
        return 1
    ids = pinned_ids()
    if win["id"] in ids:
        ids.discard(win["id"])
        msg = "solta"
    else:
        if not win.get("is_floating"):
            niri("action", "toggle-window-floating", "--id", str(win["id"]))
        ids.add(win["id"])
        msg = "fixada em todos os workspaces"
    save_ids(ids)
    if ids:
        subprocess.Popen([sys.executable, os.path.abspath(__file__), "daemon"],
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
    subprocess.run(["notify-send", "-t", "1500", "Pin", f"Janela {msg}"], capture_output=True)
    return 0


def pinned_here() -> list[int]:
    """Ids fixados que estão no workspace focado (ou todos, se nenhum estiver aqui)."""
    cur = next((w["id"] for w in json.loads(niri("-j", "workspaces") or "[]") if w["is_focused"]), None)
    wins = {w["id"]: w for w in json.loads(niri("-j", "windows") or "[]")}
    ids = [i for i in pinned_ids() if i in wins]
    here = [i for i in ids if wins[i]["workspace_id"] == cur]
    return here or ids


def foco() -> int:
    ids = pinned_here()
    if not ids:
        return 1
    niri("action", "focus-window", "--id", str(ids[0]))
    return 0


def devolver() -> int:
    ids = pinned_here()
    if not ids:
        subprocess.run(["notify-send", "-t", "1500", "Pin", "Nenhuma janela fixada"], capture_output=True)
        return 1
    wins = {w["id"]: w for w in json.loads(niri("-j", "windows") or "[]")}
    save_ids(pinned_ids() - set(ids))
    for wid in ids:
        if wins[wid].get("is_floating"):
            niri("action", "toggle-window-floating", "--id", str(wid))
        niri("action", "focus-window", "--id", str(wid))
    subprocess.run(["notify-send", "-t", "1500", "Pin", "Janela devolvida ao layout"], capture_output=True)
    return 0


def main() -> int:
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "toggle":
        return toggle()
    if cmd == "devolver":
        return devolver()
    if cmd == "foco":
        return foco()
    if cmd == "daemon":
        return daemon()
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
