#!/usr/bin/env python3
"""Testes do pin.py: python3 pin_test.py"""

import unittest

from pin import apply_event, plan_moves, prune


def ws(wid, idx, output="eDP-1"):
    return {"id": wid, "idx": idx, "output": output}


def win(wid, wsid, pos=(100.0, 50.0)):
    return {"id": wid, "workspace_id": wsid, "layout": {"tile_pos_in_workspace_view": list(pos)}}


class PlanMoves(unittest.TestCase):
    def setUp(self):
        self.workspaces = {1: ws(1, 1), 2: ws(2, 2), 3: ws(3, 3), 9: ws(9, 1, "HDMI-A-1")}
        self.windows = {7: win(7, 1)}

    def test_leva_pro_workspace_ativado(self):
        self.assertEqual(plan_moves({7}, self.windows, self.workspaces, 2, None),
                         [(7, 2, [100.0, 50.0])])

    def test_ja_esta_la(self):
        self.assertEqual(plan_moves({7}, self.windows, self.workspaces, 1, None), [])

    def test_outro_monitor_nao_mexe(self):
        self.assertEqual(plan_moves({7}, self.windows, self.workspaces, 9, None), [])

    def test_ignora_scratchpad(self):
        self.assertEqual(plan_moves({7}, self.windows, self.workspaces, 3, 3), [])

    def test_so_as_fixadas(self):
        self.windows[8] = win(8, 1)
        self.assertEqual([m[0] for m in plan_moves({7}, self.windows, self.workspaces, 2, None)], [7])


class Prune(unittest.TestCase):
    def test_espelho_vazio_nao_apaga(self):
        self.assertEqual(prune({7}, {}), {7})

    def test_tira_fechadas(self):
        self.assertEqual(prune({7, 8}, {7: win(7, 1)}), {7})


class ApplyEvent(unittest.TestCase):
    def test_fechar_remove_janela(self):
        windows, workspaces = {7: win(7, 1)}, {}
        apply_event(windows, workspaces, {"WindowClosed": {"id": 7}})
        self.assertEqual(windows, {})

    def test_ativado_devolve_id(self):
        self.assertEqual(apply_event({}, {}, {"WorkspaceActivated": {"id": 4, "focused": True}}), 4)


if __name__ == "__main__":
    unittest.main()
