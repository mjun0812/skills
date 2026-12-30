#!/usr/bin/env python3
"""flowhtml で生成した HTML を機械的に検査する。

ブラウザを使わず、標準ライブラリだけで次を確認する。

- 先頭のテンプレート目印と core-style / core-runtime ブロックがテンプレートと一致している
- {{...}} プレースホルダーが残っていない
- canvas-data JSON が妥当で、screens / edges / zones を持つ
- screens の全 id に対応する #node-<id> が DOM にあり、重複が無い
- edges の from / to と data-jump の参照先がすべて screens に実在する
- screens の zone がすべて zones に定義されている
- 外部 CDN や外部画像 (http://, https://) に依存していない

Usage:
    check_flowhtml.py <file.html>

Exit status: 0 = ok, 1 = 違反あり, 2 = 引数・ファイルの誤り
"""

from __future__ import annotations

import json
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent.parent / "assets" / "template.html"
MARKER = "<!-- flowhtml template v1 -->"
LOCKED_BLOCKS = ("core-style", "core-runtime")
BLOCK_RE = {
    name: re.compile(
        rf"<!-- flowhtml:{name} -->(.*?)<!-- /flowhtml:{name} -->",
        re.DOTALL,
    )
    for name in LOCKED_BLOCKS
}
DATA_RE = re.compile(r'<script[^>]*id="canvas-data"[^>]*>(.*?)</script>', re.DOTALL)
CSS_EXT_URL_RE = re.compile(
    r"""url\(\s*['"]?\s*(?:https?:|//)[^)'"\s]+|@import\s+(?:url\(\s*)?['"]?\s*(?:https?:|//)[^)'"\s;]+""",
    re.IGNORECASE,
)
VALID_COLORS = {"blue", "green", "orange", "purple", "slate"}


VOID_TAGS = {
    "area",
    "base",
    "br",
    "col",
    "embed",
    "hr",
    "img",
    "input",
    "link",
    "meta",
    "source",
    "track",
    "wbr",
}


class CanvasDOM(HTMLParser):
    """検査に必要なノード・属性・外部参照だけを抽出する。"""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.node_ids: list[str] = []
        self.node_dom_ids: list[str] = []
        self.nodes_with_header: set[str] = set()
        self.jumps: list[str] = []
        self.external_refs: list[str] = []
        self.flow_buttons: list[str] = []
        self._in_style = False
        self._stack: list[tuple[str, str | None]] = []

    def _current_node_id(self) -> str | None:
        for _, nid in reversed(self._stack):
            if nid is not None:
                return nid
        return None

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        """開始タグごとにノード定義・ジャンプ先・外部参照を記録する。"""
        a = dict(attrs)
        classes = set((a.get("class") or "").split())

        if tag == "style":
            self._in_style = True

        node_id: str | None = None
        if "node" in classes and a.get("data-id"):
            node_id = a["data-id"] or ""
            self.node_ids.append(node_id)
            self.node_dom_ids.append(a.get("id") or "")

        if "node-header" in classes:
            parent_nid = self._current_node_id()
            if parent_nid is not None:
                self.nodes_with_header.add(parent_nid)

        if a.get("data-jump"):
            self.jumps.append(a["data-jump"] or "")

        if a.get("data-flow"):
            self.flow_buttons.append(a["data-flow"] or "")

        inline_style = a.get("style") or ""
        for m in CSS_EXT_URL_RE.finditer(inline_style):
            self.external_refs.append(f'<{tag} style="{m.group(0)}">')

        for attr in ("src", "href", "poster", "xlink:href", "data"):
            val = (a.get(attr) or "").strip()
            if val.startswith(("http://", "https://", "//")) and tag in (
                "script",
                "link",
                "img",
                "source",
                "video",
                "audio",
                "iframe",
                "embed",
                "object",
                "image",
            ):
                self.external_refs.append(f'<{tag} {attr}="{val}">')

        srcset = a.get("srcset") or ""
        if srcset and tag in ("img", "source"):
            for m in re.finditer(r"(?:^|,)\s*((?:https?:|//)[^\s,]+)", srcset):
                self.external_refs.append(f'<{tag} srcset="{m.group(1)}">')

        if tag not in VOID_TAGS:
            self._stack.append((tag, node_id))

    def handle_endtag(self, tag: str) -> None:
        """Style ブロックおよび要素スタックの終了を記録する。"""
        if tag == "style":
            self._in_style = False
        while self._stack:
            name, _ = self._stack.pop()
            if name == tag:
                break

    def handle_data(self, data: str) -> None:
        """Style ブロック内の外部リソース参照を検出する。"""
        if self._in_style:
            for m in CSS_EXT_URL_RE.finditer(data):
                self.external_refs.append(f"<style> {m.group(0)}")


def check(path: Path) -> list[str]:
    """1 ファイルを検査し、違反メッセージの一覧を返す。"""
    errors: list[str] = []
    text = path.read_text(encoding="utf-8")
    template = TEMPLATE.read_text(encoding="utf-8")

    if not text.startswith(MARKER):
        errors.append(f"先頭行がテンプレートの目印 {MARKER} ではない")
    if "{{" in text and "}}" in text:
        errors.append("{{...}} プレースホルダーが残っている")

    for name, pattern in BLOCK_RE.items():
        tpl_m = pattern.search(template)
        doc_m = pattern.findall(text)
        if len(doc_m) != 1:
            errors.append(
                f"flowhtml:{name} ブロックは 1 つ必須 (見つかった数: {len(doc_m)})"
            )
        elif tpl_m and doc_m[0] != tpl_m.group(1):
            errors.append(
                f"flowhtml:{name} ブロックがテンプレートと一致しない (書き換え禁止)"
            )

    data_m = DATA_RE.search(text)
    data: dict[str, object] | None = None
    if not data_m:
        errors.append('<script id="canvas-data"> が見つからない')
    else:
        try:
            parsed = json.loads(data_m.group(1))
            if not isinstance(parsed, dict):
                errors.append("canvas-data は JSON オブジェクトである必要がある")
            else:
                data = parsed
        except json.JSONDecodeError as exc:
            errors.append(f"canvas-data の JSON が不正: {exc}")

    dom = CanvasDOM()
    dom.feed(text)

    if dom.external_refs:
        errors.append(
            "外部リソース参照は禁止 (自己完結 HTML にする): "
            + ", ".join(dom.external_refs[:5])
        )

    dup_nodes = sorted({i for i in dom.node_ids if dom.node_ids.count(i) > 1})
    if dup_nodes:
        errors.append(f"DOM の data-id が重複している: {', '.join(dup_nodes)}")

    for nid, dom_id in zip(dom.node_ids, dom.node_dom_ids, strict=True):
        if dom_id != f"node-{nid}":
            errors.append(
                f'ノード data-id="{nid}" の id は "node-{nid}" にする (現在: {dom_id!r})'
            )
        if nid not in dom.nodes_with_header:
            errors.append(f'ノード data-id="{nid}" の中に .node-header が無い')

    if "all" not in dom.flow_buttons:
        errors.append('上部バーに data-flow="all" のフィルタボタンが無い')

    if data is not None:
        screens = data.get("screens")
        edges = data.get("edges")
        zones = data.get("zones")

        if not isinstance(screens, list) or not screens:
            errors.append("canvas-data.screens は 1 件以上の配列にする")
            screens = []
        if not isinstance(edges, list):
            errors.append("canvas-data.edges は配列にする")
            edges = []
        if not isinstance(zones, dict) or not zones:
            errors.append("canvas-data.zones は 1 件以上のオブジェクトにする")
            zones = {}

        screen_ids = [s.get("id") for s in screens if isinstance(s, dict)]
        dup_sids = sorted({i for i in screen_ids if i and screen_ids.count(i) > 1})
        if dup_sids:
            errors.append(f"screens の id が重複している: {', '.join(dup_sids)}")

        screen_id_set = {i for i in screen_ids if isinstance(i, str) and i}
        dom_id_set = set(dom.node_ids)

        missing_dom = sorted(screen_id_set - dom_id_set)
        if missing_dom:
            errors.append(
                f"screens に定義されているが DOM に無いノード: {', '.join(missing_dom)}"
            )
        extra_dom = sorted(dom_id_set - screen_id_set)
        if extra_dom:
            errors.append(
                f"DOM にあるが screens に未定義のノード: {', '.join(extra_dom)}"
            )

        for s in screens:
            if not isinstance(s, dict):
                continue
            sid = s.get("id")
            zone = s.get("zone")
            if zone not in zones:
                errors.append(
                    f"screen {sid!r} の zone {zone!r} が zones に定義されていない"
                )

        for idx, edge in enumerate(edges):
            if not isinstance(edge, dict):
                errors.append(f"edges[{idx}] がオブジェクトではない")
                continue
            src = edge.get("from")
            dst = edge.get("to")
            if src not in screen_id_set:
                errors.append(f"edges[{idx}].from {src!r} が screens に存在しない")
            if dst not in screen_id_set:
                errors.append(f"edges[{idx}].to {dst!r} が screens に存在しない")
            if not isinstance(edge.get("label"), str):
                errors.append(f"edges[{idx}].label は文字列にする")
            color = edge.get("color", "blue")
            if color not in VALID_COLORS:
                errors.append(
                    f"edges[{idx}].color {color!r} は {sorted(VALID_COLORS)} のいずれかにする"
                )

        for target in sorted(set(dom.jumps)):
            if target not in screen_id_set:
                errors.append(f'data-jump="{target}" の遷移先が screens に存在しない')

    return errors


def main(argv: list[str]) -> int:
    """引数の HTML を検査し、結果を表示して終了コードを返す。"""
    if len(argv) != 2 or argv[1] in ("-h", "--help"):
        print("usage: check_flowhtml.py <file.html>", file=sys.stderr)
        return 2
    path = Path(argv[1])
    if not path.is_file():
        print(f"ファイルが見つからない: {path}", file=sys.stderr)
        return 2
    if not TEMPLATE.is_file():
        print(f"テンプレートが見つからない: {TEMPLATE}", file=sys.stderr)
        return 2
    errors = check(path)
    if errors:
        for e in errors:
            print(f"ERROR: {e}")
        print(f"{len(errors)} 件の違反: {path}")
        return 1
    print(f"ok: {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
