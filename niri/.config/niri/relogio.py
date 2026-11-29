#!/usr/bin/env python3
"""relogio — põe a barra mínima (hora + bateria) na camada certa, ou esconde.

A barra `relogio` da noctalia mora na camada top: a principal (overlay, esconde
sozinha) cobre ela inteira quando aparece. Só que a top fica ATRÁS de janela em
tela cheia, então em tela cheia a `relogio` sobe pra overlay. Ela some quando
as DUAS coisas valem na janela ativa: está em tela cheia (Mod+F, ou a tela
cheia do próprio site, que o niri vê como a janela inteira em fullscreen) E é
uma das janelas de vídeo abaixo. Dá `bar-layer-set`/`bar-show`/`bar-hide` por
monitor, escutando o event-stream do niri.

O niri 26.04 não expõe "is_fullscreen" na IPC, então a tela cheia é detectada
pelo tamanho: janela ativa do tamanho lógico do monitor.

A lista de vídeo é a das exceções sempre opacas do config.kdl, SEM o kitty e o
rud.cola (que estão lá por outro motivo). Mudou lá, muda aqui.
"""

from __future__ import annotations

import json
import re
import subprocess

BARRA = "relogio"
OCULTA, CIMA, BAIXO = "oculta", "overlay", "top"  # estados da barra num monitor
TOLERANCIA = 2  # px; o tamanho lógico pode vir arredondado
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


def em_tela_cheia(win: dict | None, tela: dict | None) -> bool:
    size = ((win or {}).get("layout") or {}).get("window_size")
    if not size or not tela:
        return False
    return (abs(size[0] - tela["width"]) <= TOLERANCIA
            and abs(size[1] - tela["height"]) <= TOLERANCIA)


def decide(workspaces: dict[int, dict], windows: dict[int, dict],
           telas: dict[str, dict]) -> dict[str, str]:
    """{monitor: OCULTA | CIMA | BAIXO}, pela janela ativa do workspace ativo de cada um."""
    out: dict[str, str] = {}
    for ws in workspaces.values():
        if ws.get("output") and ws.get("is_active"):
            win = windows.get(ws.get("active_window_id"))
            if not em_tela_cheia(win, telas.get(ws["output"])):
                out[ws["output"]] = BAIXO
            else:
                out[ws["output"]] = OCULTA if eh_video(win) else CIMA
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
    elif "WindowLayoutsChanged" in ev:
        for wid, layout in ev["WindowLayoutsChanged"]["changes"]:
            if wid in windows:
                windows[wid]["layout"] = layout
    elif "WindowClosed" in ev:
        windows.pop(ev["WindowClosed"]["id"], None)


def _msg(*args: str) -> None:
    subprocess.run(["noctalia", "msg", *args],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def aplicar(monitor: str, estado: str) -> None:
    if estado == OCULTA:
        _msg("bar-hide", BARRA, monitor)
    else:
        _msg("bar-layer-set", estado, BARRA, monitor)
        _msg("bar-show", BARRA, monitor)


def telas_logicas() -> dict[str, dict]:
    r = subprocess.run(["niri", "msg", "-j", "outputs"], capture_output=True, text=True)
    try:
        return {nome: o["logical"] for nome, o in json.loads(r.stdout).items() if o.get("logical")}
    except (ValueError, KeyError):
        return {}


def main() -> None:
    proc = subprocess.Popen(["niri", "msg", "-j", "event-stream"],
                            stdout=subprocess.PIPE, text=True)
    workspaces: dict[int, dict] = {}
    windows: dict[int, dict] = {}
    atual: dict[str, str] = {}
    telas = telas_logicas()
    for linha in proc.stdout:
        try:
            ev = json.loads(linha)
            apply_event(workspaces, windows, ev)
            if "WorkspacesChanged" in ev:
                telas = telas_logicas()
        except (ValueError, KeyError):
            continue
        for mon, estado in decide(workspaces, windows, telas).items():
            if atual.get(mon) != estado:
                atual[mon] = estado
                aplicar(mon, estado)


if __name__ == "__main__":
    main()
