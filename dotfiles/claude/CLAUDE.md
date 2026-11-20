# 共通ルール

- コミットメッセージや PR に Claude の署名 (`Co-Authored-By: Claude ...`、`Generated with Claude Code` など) を入れない。
- パスワードが要る特権コマンドは、Omarchy の流儀に従い `pkexec` で実行し、polkit の認証画面でユーザーに入力してもらう。
