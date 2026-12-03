;;; -*- lexical-binding: t; -*-
(defun my/org-tab-width ()
  "Org requires `tab-width' 8; named so reloads don't stack hook copies."
  (setq tab-width 8))

(use-package org
  :straight nil
  :ensure nil
  :defer t
  :hook
  (org-mode . org-indent-mode)
  (org-mode . visual-line-mode) ;; Word wrap
  (org-mode . my/org-tab-width)
  :config
  (setq
   org-refile-targets '((org-agenda-files :maxlevel . 3))
   org-refile-use-outline-path 'file
   org-outline-path-complete-in-steps nil
   org-refile-allow-creating-parent-nodes 'confirm
   org-log-done 'time
   org-html-checkbox-type 'html
   org-reverse-note-order t ; Refiles to top of subheading
   org-link-descriptive nil
   org-todo-keyword-faces
   '(
     ("HOLD" . "orange")
     ("WORK" . "yellow")
     ("WAIT" . "red")
     ("STRT" . "red")
     ;; ("CANCELED" . (:foreground "blue" :weight bold))
     ))
  :general
  (:keymaps 'org-mode-map
            :states 'normal
            "RET" 'org-open-at-point-global
            "TAB" 'org-cycle)
  (:keymaps 'org-mode-map
             ;; NOTE: keymaps specified with :keymaps must be quoted
             :states 'normal
             ;; :keymaps 'org-mode-map
             :prefix ","
             ","  'org-ctrl-c-ctrl-c 
             "/"  'org-update-statistics-cookies
             "#"  'org-table-align
             "a"  'org-agenda
             "i"  '(:ignore t :which-key "Insert")
             "is" '((lambda () (interactive) (org-insert-structure-template "src")) :which-key "src")
             "il" 'org-insert-structure-template
             "id" '((lambda () (interactive) (org-insert-time-stamp nil t t)) :which-key "insert date")
             "s"  '(:ignore t :which-key "Subtree")
             "sa" 'org-archive-subtree
             "si" 'evil-org-org-insert-todo-heading-respect-content-below
             "sl" 'org-demote-subtree
             "sh" 'org-promote-subtree
             "sn" 'org-toggle-narrow-to-subtree
             "ss" 'org-sparse-tree
             "S"  'org-search-view
             "sj" 'org-move-subtree-down
             "sk" 'org-move-subtree-up
             "ds" 'org-schedule
             "e"  'org-export-dispatch
             "t"  'org-todo
             "r"  'org-refile
             "T"  'org-show-todo-tree
             "c"  'org-toggle-checkbox
             "h"  'consult-org-heading
             )
  )

;; Global mode that only affects agenda views: enable once when the agenda
;; loads, rather than re-toggling it from every org buffer's hook.
(use-package org-super-agenda
  :after org-agenda
  :config (org-super-agenda-mode))

;; (use-package org-modern
;;   :hook (org-mode . org-modern-mode))

;; Hidden heading stars use `org-hide', whose foreground only matches the
;; theme background.  With the TTY background left transparent (theme.el) that
;; colour no longer matches, so the stars show.  Draw them as spaces instead.
(use-package org-superstar
  :hook (org-mode . org-superstar-mode)
  :custom
  (org-superstar-leading-bullet ?\s))

(defun my/org-indent-blank-stars (set-line-properties &rest args)
  "Draw `org-indent-mode's virtual heading stars as spaces.
Covers `line-prefix' and the per-line `wrap-prefix' of wrapped headings."
  (let ((bol (line-beginning-position)))
    (apply set-line-properties args)
    (dolist (prop '(line-prefix wrap-prefix))
      (when-let* ((prefix (get-text-property bol prop)))
        (subst-char-in-string ?* ?\s prefix t)))))

(with-eval-after-load 'org-indent
  (advice-add 'org-indent-set-line-properties
              :around #'my/org-indent-blank-stars))

;; https://blog.aaronbieber.com/2017/03/19/organizing-notes-with-refile.html

;; (add-hook 'org-mode-hook
;;           (lambda ()
;;             (load-theme 'kaolin-dark t)
;;             (set-face-background 'default "unspecified-bg")))

(use-package evil-org
  ;; :defer t
  :after org
  :hook (org-mode . (lambda () evil-org-mode))
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

;; Auto-update todo state based on subtasks
(defun org-summary-todo (n-done n-not-done)
  "Switch entry to DONE when all subentries are done, to TODO otherwise."
  (let (org-log-done org-log-states)
    (org-todo (if (= n-not-done 0) "DONE" "TODO"))))

(add-hook 'org-after-todo-statistics-hook #'org-summary-todo)


(use-package htmlize)
