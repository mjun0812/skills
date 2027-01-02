# mjun-ui-design

[English](README.md)

UIやWebページを作るときのdesign規範と、mjunの好みをまとめる。

`disable-model-invocation: true`を指定しているため、ユーザーが名前で指定したときだけ実行する。

## 使い方

- `/mjun-ui-design このCLIの紹介ページを作って`
- `/mjun-ui-design 設定画面を見やすくして`

Codexでは`$mjun-ui-design`で指定する。

## 内容

| 場所                           | 書いてあること                                                     |
| ------------------------------ | ------------------------------------------------------------------ |
| `DESIGN.md`                    | 白黒のデザインの規範。色、文字、余白、コンポーネント、文言の決まり |
| `design-preview.html`          | 規範の見た目をブラウザーで確かめる見本                             |
| [`SKILL.md`](SKILL.md)         | 使い方と、各項目をいつ読むかを示す索引                             |
| [`preferences/`](preferences/) | 画面に何を置き、どう見せるかについて、好みごとに1ファイルで記載    |

## 動作

- `README.md`に載せるバッジは[shieldcn](https://shieldcn.dev/)で作る。
- 見た目の案を頼まれたときと、今ある画面の見た目を変えるときは、今の状態と並べたHTMLを`.tmp/`に作り、開いて見せる。
- プロジェクトに独自の`DESIGN.md`があり、内容が食い違う場合は、プロジェクトの`DESIGN.md`に従う。
- 判断に使った規範と好みを、変えた選択と一緒に報告する。

## 規範と好みの変更

- 好みを足すときは`preferences/`にファイルを作り、`SKILL.md`の索引にリンクと適用する場面を足す。
- 色や寸法を変えるときは、`DESIGN.md`と`design-preview.html`の両方を直す。

## 依存

なし。

## 出典

規範は[shadcn/ui](https://ui.shadcn.com)を参考にした。`design-preview.html`のアイコンは[lucide](https://lucide.dev)(ISC License)と[svgl](https://svgl.app)から取得した。
