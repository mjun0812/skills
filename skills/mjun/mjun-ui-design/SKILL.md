---
name: mjun-ui-design
description: UIやWebページのdesignの規範と、mjunの好みの索引。名前で指定されたときだけ使う。
disable-model-invocation: true
---

# mjun-ui-design

画面を作る前に[DESIGN.md](DESIGN.md)を全文読む。下の索引で今回の作業に当てはまる好みを選び、リンク先の全文を読む。
CSSやアイコンのSVGは、[design-preview.html](design-preview.html)を要素の名前で検索し、該当する箇所だけを読んで写す。
プロジェクトに独自の`DESIGN.md`があれば、食い違う点はそちらに従う。

最後の報告には、判断に使った規範と好みの名前を、それで変えた選択と一緒に挙げる。本体を読んでいないものは報告に挙げない。

## 好みの索引

| 好み                                                                  | いつ読むか                                                 |
| --------------------------------------------------------------------- | ---------------------------------------------------------- |
| [実物を見せて決める](preferences/show-the-real-thing.md)              | 見た目の案を求められたときや、既存画面の見た目を変えるとき |
| [状態が変わっても動かさない](preferences/keep-layout-still.md)        | エラーや実行中の表示、件数など変化する内容を置くとき       |
| [項目を絞る](preferences/show-fewer-things.md)                        | アプリや設定画面、メニューに何を置くか決めるとき           |
| [見出しと中身を分ける](preferences/separate-headings-from-content.md) | 一覧やフォーム、設定を区画に分けるとき                     |
| [差分は色で見せる](preferences/color-the-diff.md)                     | 変更前後や競合する内容を見比べる画面を作るとき             |
| [バッジはshieldcnで作る](preferences/readme-badges.md)                | `README.md`にバッジを載せるとき                            |
| [手本にする画面](preferences/reference-designs.md)                    | `DESIGN.md`に決まりのない画面や部品を作るとき              |
