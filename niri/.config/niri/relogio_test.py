#!/usr/bin/env python3
"""Testes do relogio.py: python3 relogio_test.py"""

import unittest

from relogio import apply_event, decide, eh_video


def ws(wid, output="eDP-1", active=True, win=None):
    return {"id": wid, "output": output, "is_active": active, "active_window_id": win}


def win(wid, title="", app_id=""):
    return {"id": wid, "title": title, "app_id": app_id}


class EhVideo(unittest.TestCase):
    def test_youtube_pelo_titulo(self):
        self.assertTrue(eh_video(win(1, "Aula - YouTube — Mozilla Firefox")))

    def test_pip_exige_titulo_exato(self):
        self.assertTrue(eh_video(win(1, "Picture-in-Picture")))
        self.assertFalse(eh_video(win(1, "Meu Picture-in-Picture")))

    def test_wl_mirror_pelo_app_id(self):
        self.assertTrue(eh_video(win(1, app_id="wl_mirror")))

    def test_kitty_e_cola_nao_sao_video(self):
        self.assertFalse(eh_video(win(1, app_id="kitty")))
        self.assertFalse(eh_video(win(1, app_id="rud.cola")))

    def test_sem_janela(self):
        self.assertFalse(eh_video(None))


class Decide(unittest.TestCase):
    def test_video_esconde_so_no_monitor_dele(self):
        wss = {1: ws(1, "eDP-1", win=10), 2: ws(2, "HDMI-A-1", win=11)}
        wins = {10: win(10, "x - YouTube"), 11: win(11, "nota")}
        self.assertEqual(decide(wss, wins), {"eDP-1": False, "HDMI-A-1": True})

    def test_workspace_inativo_ignorado(self):
        wss = {1: ws(1, active=False, win=10)}
        self.assertEqual(decide(wss, {10: win(10, "YouTube")}), {})

    def test_workspace_vazio_mostra(self):
        self.assertEqual(decide({1: ws(1)}, {}), {"eDP-1": True})


class Eventos(unittest.TestCase):
    def test_troca_de_janela_ativa_e_titulo(self):
        wss, wins = {}, {}
        apply_event(wss, wins, {"WorkspacesChanged": {"workspaces": [ws(1, win=10)]}})
        apply_event(wss, wins, {"WindowOpenedOrChanged": {"window": win(10, "nota")}})
        self.assertEqual(decide(wss, wins), {"eDP-1": True})
        apply_event(wss, wins, {"WindowOpenedOrChanged": {"window": win(10, "YouTube")}})
        self.assertEqual(decide(wss, wins), {"eDP-1": False})
        apply_event(wss, wins, {"WorkspaceActiveWindowChanged":
                                {"workspace_id": 1, "active_window_id": None}})
        self.assertEqual(decide(wss, wins), {"eDP-1": True})

    def test_janela_fechada(self):
        wss, wins = {1: ws(1, win=10)}, {10: win(10, "YouTube")}
        apply_event(wss, wins, {"WindowClosed": {"id": 10}})
        self.assertEqual(decide(wss, wins), {"eDP-1": True})


if __name__ == "__main__":
    unittest.main()
