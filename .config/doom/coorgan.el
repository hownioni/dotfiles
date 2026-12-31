;;; coorgan.el --- Coorgan: notas y tareas del proyecto -*- lexical-binding: t; -*-

(defvar my/coorgan-dir "~/repos/Cominform/"
  "Repo de planeación; contiene los repos de cada proyecto.")

(defconst my/coorgan--adr-regexp "\\`\\([0-9]\\{4\\}\\)-.*\\.org\\'"
  "Nombre de archivo de un ADR: NNNN-slug.org.")

(defun my/coorgan-files ()
  "dashboard y bandeja de la planeación, y tasks.org de cada proyecto."
  (mapcan (lambda (pattern)
            (file-expand-wildcards (expand-file-name pattern my/coorgan-dir)))
          '("dashboard.org" "bandeja.org" "projects/*/tasks.org")))

(defvar my/coorgan--decision nil "Título de la decisión que se está capturando.")

(defun my/coorgan--decisions-dir ()
  "docs/decisions/ del proyecto actual, o el de la planeación si está fuera de Coorgan."
  (let ((root (doom-project-root)))
    (expand-file-name "docs/decisions/"
                      (if (and root (file-in-directory-p root my/coorgan-dir))
                          root
                        my/coorgan-dir))))

(defun my/coorgan-nueva-decision ()
  "Pide el título y devuelve la ruta de un ADR nuevo: docs/decisions/NNNN-slug.org.
Crea la carpeta y su index.org si no existen.
El número es el mayor existente + 1, así un ADR borrado no provoca choques."
  (require 'ucs-normalize)
  (let* ((dir (my/coorgan--decisions-dir))
         (index (expand-file-name "index.org" dir))
         (titulo (string-trim (read-string "Decisión: ")))
         (_ (when (string-empty-p titulo) (user-error "Título vacío")))
         (ascii (replace-regexp-in-string
                 "[^[:ascii:]]" "" (ucs-normalize-NFD-string (downcase titulo))))
         (slug (string-trim (replace-regexp-in-string "[^a-z0-9]+" "-" ascii) "-" "-")))
    (when (string-empty-p slug)
      (user-error "El título necesita al menos una letra latina o un número"))
    (make-directory dir t)
    (unless (file-exists-p index)
      (write-region "#+title: Decisiones\n#+BEGIN: adr-index\n#+END:\n" nil index))
    (setq my/coorgan--decision titulo)
    (let ((n (1+ (apply #'max 0
                        (mapcar (lambda (f)
                                  (string-match my/coorgan--adr-regexp f)
                                  (string-to-number (match-string 1 f)))
                                (directory-files dir nil my/coorgan--adr-regexp))))))
      (expand-file-name (format "%04d-%s.org" n slug) dir))))

(defun my/coorgan-actualizar-indice ()
  "Actualiza y guarda el index.org junto a la decisión recién capturada."
  (unless org-note-abort
    (let* ((index (expand-file-name
                   "index.org"
                   (file-name-directory (buffer-file-name (org-capture-get :buffer)))))
           (abierto (find-buffer-visiting index))
           (buf (or abierto (find-file-noselect index))))
      (with-current-buffer buf
        (org-update-all-dblocks)
        (save-buffer))
      (unless abierto (kill-buffer buf)))))

(defun org-dblock-write:adr-index (_params)
  "Tabla de los ADRs junto al archivo actual: número, título, estado y autor."
  (insert "| N | Decisión | Estado | Autor |\n|-\n")
  (dolist (f (directory-files default-directory t my/coorgan--adr-regexp))
    (let ((kw (with-temp-buffer
                (insert-file-contents f)
                (let ((org-inhibit-startup t)) (delay-mode-hooks (org-mode)))
                (org-collect-keywords '("TITLE" "ESTADO" "AUTHOR")))))
      (insert (format "| %s | [[file:%s][%s]] | %s | %s |\n"
                      (substring (file-name-nondirectory f) 0 4)
                      (file-name-nondirectory f)
                      (or (cadr (assoc "TITLE" kw)) "?")
                      (or (cadr (assoc "ESTADO" kw)) "?")
                      (or (cadr (assoc "AUTHOR" kw)) "?")))))
  (org-table-align))

(defun my/coorgan--en-curso (file)
  "Filas (incremento terminado deadline tarea tiempo) de cada incremento DOING de FILE."
  (with-temp-buffer
    (insert-file-contents file)
    (let ((org-inhibit-startup t)) (delay-mode-hooks (org-mode)))
    (org-clock-sum)
    (org-map-entries
     (lambda ()
       (let ((titulo (org-get-heading t t t t))
             (terminado (or (org-entry-get nil "TERMINADO") ""))
             (deadline (org-entry-get nil "DEADLINE"))
             (minutos (get-text-property (point) :org-clock-minutes))
             (tareas (delq nil
                           (org-map-entries
                            (lambda ()
                              (and (> (org-current-level) 1)
                                   (not (save-excursion
                                          (let ((fin (save-excursion (org-end-of-subtree t))))
                                            (end-of-line)
                                            (re-search-forward "^\\*+ DOING " fin t))))
                                   (org-get-heading t t t t)))
                            "/DOING" 'tree))))
         (mapcar (lambda (s) (replace-regexp-in-string " *\\[[0-9/%]*\\]" "" s))
                 (list titulo
                       terminado
                       (if deadline (substring deadline 1 11) "")
                       (string-join tareas ", ")
                       (if minutos (org-duration-from-minutes minutos) "")))))
     "LEVEL=1/DOING")))

(defun org-dblock-write:projects-index (_params)
  "Tabla de projects/: incremento en curso, criterio, deadline, tarea y tiempo."
  (insert "| Proyecto | Incremento | Terminado cuando | Deadline | En curso | Tiempo |\n| | | <0> | | | |\n|-\n")
  (dolist (dir (seq-filter #'file-directory-p
                           (file-expand-wildcards (expand-file-name "projects/*" my/coorgan-dir))))
    (let* ((tasks (expand-file-name "tasks.org" dir))
           (nombre (file-name-nondirectory dir))
           (existe (file-exists-p tasks)))
      (dolist (fila (or (and existe (my/coorgan--en-curso tasks)) '(("—" "" "" "" ""))))
        (insert (format "| %s | %s |\n"
                        (if existe (format "[[file:projects/%s/tasks.org][%s]]" nombre nombre) nombre)
                        (string-join fila " | "))))))
  (org-table-align)
  (save-excursion (forward-line -1) (org-table-shrink)))

(defun my/coorgan--terminado-a-texto ()
  "Copia cada propiedad :TERMINADO: como párrafo bajo su cajón; pandoc omite las propiedades."
  (goto-char (point-min))
  (let ((case-fold-search t))
    (while (re-search-forward "^[ \t]*:TERMINADO:[ \t]+\\(.*[^ \t\n]\\)" nil t)
      (let ((valor (match-string 1)))
        (when (re-search-forward "^[ \t]*:END:[ \t]*$" nil t)
          (insert "\n\n*Terminado:* " valor "\n"))))))

(defun my/coorgan-export-gemini ()
  "Exporta a Markdown (pandoc, gfm) todos los .org de Coorgan a .gemini_notebook/.
Nombres planos: docs/decisions/0001-x.org → docs-decisions-0001-x.md."
  (interactive)
  (unless (executable-find "pandoc") (user-error "pandoc no está instalado"))
  (let* ((root (expand-file-name my/coorgan-dir))
         (out (expand-file-name ".gemini_notebook/" root))
         (files (seq-remove (lambda (f) (string-match-p "\\(\\`\\|/\\)\\." (file-relative-name f root)))
                            (directory-files-recursively root "\\.org\\'")))
         (fallidos nil))
    (make-directory out t)
    (dolist (f files)
      (let ((md (concat (replace-regexp-in-string
                         "/" "-" (file-name-sans-extension (file-relative-name f root)))
                        ".md")))
        (unless (eq 0 (with-temp-buffer
                        (insert-file-contents f)
                        (my/coorgan--terminado-a-texto)
                        (call-process-region nil nil "pandoc" nil nil nil
                                             "-f" "org" "-t" "gfm-raw_html" "-s"
                                             "-o" (expand-file-name md out))))
          (push (file-relative-name f root) fallidos))))
    (if fallidos
        (message "Exportados %d de %d a %s; fallaron %d: %s"
                 (- (length files) (length fallidos)) (length files) out
                 (length fallidos) (string-join (nreverse fallidos) ", "))
      (message "Exportados %d archivos a %s" (length files) out))))

(after! org
  (require 'org-checklist)
  (setq org-agenda-files (cons org-directory (my/coorgan-files))))

(after! org-agenda
  (add-to-list 'org-agenda-custom-commands
               '("c" "Coorgan"
                 ((agenda "" ((org-agenda-span 'week)))
                  (todo "DOING" ((org-agenda-overriding-header "En curso")))
                  (todo "NEXT"  ((org-agenda-overriding-header "Siguiente")))))))

(after! org-capture
  (let ((bandeja (expand-file-name "bandeja.org" my/coorgan-dir)))
    (dolist (tpl `(("c" "Coorgan")
                   ("cc" "A la bandeja" entry
                    (file ,bandeja)
                    "* BACKLOG %?\n%U\n%a")
                   ("cd" "Decisión (ADR nuevo)" plain
                    (file my/coorgan-nueva-decision)
                    "#+title: %(identity my/coorgan--decision)\n#+author: hownioni\n#+date: %u\n#+estado: vigente\n\n* Contexto\n%?\n* Alternativas\n* Elegido y por qué\n"
                    :after-finalize my/coorgan-actualizar-indice)))
      (add-to-list 'org-capture-templates tpl t))))

;;; coorgan.el ends here
