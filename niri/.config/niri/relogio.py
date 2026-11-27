#!/usr/bin/env python3
"""relogio — esconde a barra mínima (hora + bateria) quando a janela ativa é vídeo.

A barra `relogio` da noctalia fica na camada overlay, então aparece até sobre
janela em tela cheia. Em vídeo ela só atrapalha: este script escuta o
event-stream do niri e dá `bar-hide`/`bar-show` por monitor, olhando a janela
ativa do workspace ativo de cada um.

A lista de "vídeo" é a das exceções sempre opacas do config.kdl, SEM o kitty
e o rud.cola (que estão lá por outro motivo). Mudou lá, muda aqui.
"""

from __future__ import annotations

import json
import re
import subprocess

BARRA = "relogio"
VIDEO = [
    ("title", r"YouTube"),
    ("title", r"Paramount"),
    ("title", r"Meet"),
    ("title", r"^Picture-in-Picture$"),
    ("title", r"^Ligação do WhatsApp"),
    ("app_id", r"wl_mirror"),
]


def eh_video(win: dict | None) -> bool:
    if not win:
        return False
    return any(re.search(pad, win.get(campo) or "") for campo, pad in VIDEO)


def decide(workspaces: dict[int, dict], windows: dict[int, dict]) -> dict[str, bool]:
    """{monitor: barra visível?}, pela janela ativa do workspace ativo de cada um."""
    out: dict[str, bool] = {}
    for ws in workspaces.values():
        if ws.get("output") and ws.get("is_active"):
            out[ws["output"]] = not eh_video(windows.get(ws.get("active_window_id")))
    return out


def apply_event(workspaces: dict, windows: dict, ev: dict) -> None:
    """Mantém o espelho do estado do niri a partir de um evento do event-stream."""
    if "WorkspacesChanged" in ev:
        workspaces.clear()
        workspaces.update({w["id"]: w for w in ev["WorkspacesChanged"]["workspaces"]})
    elif "WorkspaceActivated" in ev:
        a = ev["WorkspaceActivated"]
        alvo = workspaces.get(a["id"])
        if alvo:
            for w in workspaces.values():
                if w.get("output") == alvo.get("output"):
                    w["is_active"] = w["id"] == a["id"]
    elif "WorkspaceActiveWindowChanged" in ev:
        a = ev["WorkspaceActiveWindowChanged"]
        if a["workspace_id"] in workspaces:
            workspaces[a["workspace_id"]]["active_window_id"] = a["active_window_id"]
    elif "WindowsChanged" in ev:
        windows.clear()
        windows.update({w["id"]: w for w in ev["WindowsChanged"]["windows"]})
    elif "WindowOpenedOrChanged" in ev:
        w = ev["WindowOpenedOrChanged"]["window"]
        windows[w["id"]] = w
    elif "WindowClosed" in ev:
        windows.pop(ev["WindowClosed"]["id"], None)


def aplicar(monitor: str, visivel: bool) -> None:
    subprocess.run(["noctalia", "msg", "bar-show" if visivel else "bar-hide", BARRA, monitor],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def main() -> None:
    proc = subprocess.Popen(["niri", "msg", "-j", "event-stream"],
                            stdout=subprocess.PIPE, text=True)
    workspaces: dict[int, dict] = {}
    windows: dict[int, dict] = {}
    atual: dict[str, bool] = {}
    for linha in proc.stdout:
        try:
            apply_event(workspaces, windows, json.loads(linha))
        except (ValueError, KeyError):
            continue
        for mon, visivel in decide(workspaces, windows).items():
            if atual.get(mon) != visivel:
                atual[mon] = visivel
                aplicar(mon, visivel)


if __name__ == "__main__":
    main()
