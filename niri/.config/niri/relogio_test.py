#!/usr/bin/env python3
"""Testes do relogio.py: python3 relogio_test.py"""

import unittest

from relogio import BAIXO, CIMA, OCULTA, apply_event, decide, eh_video, em_tela_cheia

NOTE = {"width": 1536, "height": 960}
HDMI = {"width": 1920, "height": 1080}
TELAS = {"eDP-1": NOTE, "HDMI-A-1": HDMI}


def ws(wid, output="eDP-1", active=True, win=None):
    return {"id": wid, "output": output, "is_active": active, "active_window_id": win}


def win(wid, size, title="x - YouTube", app_id=""):
    return {"id": wid, "title": title, "app_id": app_id, "layout": {"window_size": list(size)}}


class TelaCheia(unittest.TestCase):
    def test_tamanho_do_monitor(self):
        self.assertTrue(em_tela_cheia(win(1, (1536, 960)), NOTE))

    def test_tolerancia_de_arredondamento(self):
        self.assertTrue(em_tela_cheia(win(1, (1535, 961)), NOTE))

    def test_janela_solo_com_struts_nao_conta(self):
        self.assertFalse(em_tela_cheia(win(1, (1528, 930)), NOTE))

    def test_sem_janela_ou_sem_tela(self):
        self.assertFalse(em_tela_cheia(None, NOTE))
        self.assertFalse(em_tela_cheia(win(1, (1536, 960)), None))


class EhVideo(unittest.TestCase):
    def test_youtube_pelo_titulo(self):
        self.assertTrue(eh_video(win(1, (1, 1), "Aula - YouTube — Mozilla Firefox")))

    def test_pip_exige_titulo_exato(self):
        self.assertTrue(eh_video(win(1, (1, 1), "Picture-in-Picture")))
        self.assertFalse(eh_video(win(1, (1, 1), "Meu Picture-in-Picture")))

    def test_wl_mirror_pelo_app_id(self):
        self.assertTrue(eh_video(win(1, (1, 1), "", "wl_mirror")))

    def test_kitty_e_cola_nao_sao_video(self):
        self.assertFalse(eh_video(win(1, (1, 1), "", "kitty")))
        self.assertFalse(eh_video(win(1, (1, 1), "", "rud.cola")))

    def test_sem_janela(self):
        self.assertFalse(eh_video(None))


class Decide(unittest.TestCase):
    def test_esconde_so_no_monitor_em_tela_cheia(self):
        wss = {1: ws(1, "eDP-1", win=10), 2: ws(2, "HDMI-A-1", win=11)}
        wins = {10: win(10, (1536, 960)), 11: win(11, (900, 1000))}
        self.assertEqual(decide(wss, wins, TELAS), {"eDP-1": OCULTA, "HDMI-A-1": BAIXO})

    def test_tela_cheia_de_janela_comum_sobe_pra_overlay(self):
        wss = {1: ws(1, win=10)}
        wins = {10: win(10, (1536, 960), "nota", "obsidian")}
        self.assertEqual(decide(wss, wins, TELAS), {"eDP-1": CIMA})

    def test_video_fora_da_tela_cheia_fica_embaixo_da_principal(self):
        wss = {1: ws(1, win=10)}
        self.assertEqual(decide(wss, {10: win(10, (760, 940))}, TELAS), {"eDP-1": BAIXO})

    def test_tamanho_do_note_no_hdmi_nao_conta(self):
        wss = {1: ws(1, "HDMI-A-1", win=10)}
        self.assertEqual(decide(wss, {10: win(10, (1536, 960))}, TELAS), {"HDMI-A-1": BAIXO})

    def test_workspace_inativo_ignorado(self):
        wss = {1: ws(1, active=False, win=10)}
        self.assertEqual(decide(wss, {10: win(10, (1536, 960))}, TELAS), {})

    def test_workspace_vazio_mostra(self):
        self.assertEqual(decide({1: ws(1)}, {}, TELAS), {"eDP-1": BAIXO})


class Eventos(unittest.TestCase):
    def test_entra_e_sai_da_tela_cheia(self):
        wss, wins = {}, {}
        apply_event(wss, wins, {"WorkspacesChanged": {"workspaces": [ws(1, win=10)]}})
        apply_event(wss, wins, {"WindowOpenedOrChanged": {"window": win(10, (760, 940))}})
        self.assertEqual(decide(wss, wins, TELAS), {"eDP-1": BAIXO})
        apply_event(wss, wins, {"WindowLayoutsChanged": {"changes": [
            [10, {"window_size": [1536, 960]}]]}})
        self.assertEqual(decide(wss, wins, TELAS), {"eDP-1": OCULTA})
        apply_event(wss, wins, {"WindowLayoutsChanged": {"changes": [
            [10, {"window_size": [760, 940]}]]}})
        self.assertEqual(decide(wss, wins, TELAS), {"eDP-1": BAIXO})

    def test_janela_fechada(self):
        wss, wins = {1: ws(1, win=10)}, {10: win(10, (1536, 960))}
        apply_event(wss, wins, {"WindowClosed": {"id": 10}})
        self.assertEqual(decide(wss, wins, TELAS), {"eDP-1": BAIXO})


if __name__ == "__main__":
    unittest.main()
