;;; rex --- Rex terminal tweaks  -*- lexical-binding: t; -*-
;;; Commentary:
;; Rex scrolls the alternate screen by sending arrow keys, so the wheel works
;; without mouse tracking; clicks need `xterm-mouse-mode'.
;;; Code:

(defun my/tty-rex-mouse ()
  "Enable xterm mouse tracking on TTY frames inside a Rex pane."
  (when (and (not (display-graphic-p))
             (getenv "REX_BLOCK"))
    (xterm-mouse-mode 1)))

(add-hook 'tty-setup-hook #'my/tty-rex-mouse)
(add-hook 'emacs-startup-hook #'my/tty-rex-mouse)

;;; rex.el ends here
