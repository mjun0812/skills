# terminal-browser

[English](README.md)

[terminal-browser](https://github.com/zenbu-labs/terminal-browser)(ターミナルのpaneの中に描画されるブラウザ)で、WebページやローカルのHTMLファイルをユーザーに見せ、開いているタブを操作する。

terminal-browserと明示して依頼したときや、terminal-browserで開いているタブを読む・操作するときに使う。terminal-browserと明示されていないブラウザ操作(データの取得、テスト、自動化、ユーザーのChromeでの操作)には使わない。

## 使い方

- 「terminal-browserで `http://localhost:3000` を開いて」
- 「このHTMLをterminal-browserで横に出して」
- 「terminal-browserで開いているタブのフォームに入力して送信して」

## 動作

- ページは `terminal-browser open <URLまたはパス> --split right` で、agentのpaneの隣に開く。隣にブラウザがすでに開いていれば、新しいtabとして足す。
- タブは `terminal-browser action -- <command>` で操作する。コマンドの体系はagent-browserのCLIと同じである。
- 最後の操作のあとに `terminal-browser action done` を実行し、タブに出る操作中の表示を消す。
- コマンドのoptionはskillに列挙せず、`terminal-browser <command> --help` で調べる。入っているterminal-browserの版と食い違わないようにするためである。
- 開いたブラウザは、閉じるよう依頼されない限り閉じない。

## 依存

- `terminal-browser` CLI
- kitty graphics protocolに対応したterminal(Ghostty、Rex、kitty、WezTermなど)

## 出典

terminal-browserに同梱されているskill([`skill/terminal-browser`](https://github.com/zenbu-labs/terminal-browser/tree/main/skill/terminal-browser)、MIT License)を参考にした。同梱のskillはリリース時に `--help` の出力を埋め込んで生成されるため、このskillは `--help` を参照する形にしている。
