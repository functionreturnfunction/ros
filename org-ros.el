;;; org-ros.el --- Rahul's Org-Mode Screenshot -*- lexical-binding: t; -*-

;; Author: Rahul Martim Juliato <rahul.juliato@gmail.com>
;; Version: 0.1.0
;; URL: https://github.com/LionyxML/ros
;; Package-Requires: ((emacs "24.1"))
;; SPDX-License-Identifier: GPL-2.0-or-later

;;; Commentary:
;;  ros is invoked with "M-x org-ros", then it waits for your selection, takes a
;; screenshot and saves it as orgfileopened.org_YYYYMMDD_hhmmss.png.
;;
;;  It then adds a link to your org file and turns ON display-inline-images
;; showing you the recently screenshoted image.
;;
;;  By default it tries to use system "scrot" software (you need to install it
;; on your system), and if it fails "screencapture" is used (for MacOS users
;; it is installed by default).  You can change this defaults and its switches
;; by editing org-ros-* variables.
;;
;;  Track updates, contact the author, see contributors and a demo on Github.

;;; Code:
(require 'org)

(defgroup org-ros nil
  "Screenshot tool for `org-mode'."
  :group 'tools
  :prefix "org-ros-*")

(defcustom org-ros-primary-screencapture "scrot"
  "Primary screencapture software (usually set to Linux systems)."
  :type 'string)

(defcustom org-ros-primary-screencapture-switch "-s"
  "Primary screencapture software selection switch."
  :type 'string)

(defcustom org-ros-secondary-screencapture "screencapture"
  "Secondary screencapture software, if first fails to load (usually set to MacOS systems)."
  :type 'string)

(defcustom org-ros-secondary-screencapture-switch "-i"
  "Secondary screencapture software selection switch."
  :type 'string)

(defcustom org-ros-windows-screencapture "powershell.exe"
  "Windows screencapture software."
  :type 'string)

;;;###autoload (put 'org-ros-directory 'safe-local-variable 'stringp)
(defcustom org-ros-directory nil
  "Directory to store screenshots.
When nil (the default), `org-ros' will create screenshots within the same
directory as the current org file (plus the value of `org-ros-subdirectory' if
set)."
  :type 'string
  :safe #'stringp)

(defcustom org-ros-subdirectory ""
  "Subdirectory to store screenshots."
  :type 'string)

(defconst org-ros-install-directory
  (file-name-directory (or load-file-name buffer-file-name))
  "Base directory in which `org-ros' is installed.")

;;;###autoload (put 'org-ros-image-link-format-function 'safe-local-variable 'functionp)
(defcustom org-ros-image-link-format-function #'org-ros-default-image-link-format
  "Function to call to format and insert image links.

see `org-ros-default-image-link-format' for necessary signature"
  :type 'function
  :safe #'functionp)

;;;###autoload (put 'org-ros-image-file-name-function 'safe-local-variable 'functionp)
(defcustom org-ros-image-file-name-function #'org-ros-default-file-name
  "Function to call to name newly-generated screenshot files.

see `org-ros-default-file-name' for necessary signature"
  :type 'function
  :safe #'functionp)

;;;###autoload (put 'org-ros-image-display-name-function 'safe-local-variable 'functionp)
(defcustom org-ros-image-display-name-function #'org-ros-default-display-name
  "Function to call to label newly-generated screenshot files.

see `org-ros-default-display-name' for necessary signature"
  :type 'function
  :safe #'functionp)

;;;###autoload (put 'org-ros-image-file-extension 'safe-local-variable 'stringp)
(defcustom org-ros-image-file-extension "png"
  "Extension to use for generated image files.
This should only be the file extension, the separator (period) will be applied
automatically."
  :type 'string
  :safe #'stringp)

(defun org-ros-default-image-link-format (filepath display-name)
  "Format an `org-mode' image link to FILEPATH behind DISPLAY-NAME.
Images in org should not have a description part per documentation at:
https://orgmode.org/manual/Images.html

Overriding this with something like the following should result in usable images
being generated:

\(setq org-ros-default-image-link-format
      (lambda (filepath display-name)
        (concat \"[[\" filepath \"]]\")))"
  (concat "[[" filepath "]" "[" display-name "]]"))

(defun org-ros-default-file-name ()
  "Generate a string to use as the name for a new screenshot."
  (concat (file-name-nondirectory buffer-file-name)
          "_"
          (format-time-string "%Y%m%d_%H%M%S")))

(defun org-ros-default-display-name (filename full-filename)
  "Generate a string to use as the label for a new screenshot, default FILENAME."
  (read-string
   (format "Name the screenshot (default: \"%s\"): " filename)
   nil nil full-filename))

;;;###autoload
(defun org-ros ()
  "Screenshots an image to an org-file."
  (interactive)
  (when (not (functionp org-ros-image-file-name-function))
      (error "`org-ros-image-file-name-function' is not a valid function"))
  (when (not (functionp org-ros-image-display-name-function))
      (error "`org-ros-image-display-name-function' is not a valid function"))
  (when (not (functionp org-ros-image-link-format-function))
      (error "`org-ros-image-link-format-function' is not a valid function"))

  (if buffer-file-name
      (progn
        (message "Waiting for region selection with mouse...")
        (if org-ros-subdirectory
            (make-directory org-ros-subdirectory t))
        (let* ((base-filename (funcall org-ros-image-file-name-function))
               (full-filename (concat base-filename "." org-ros-image-file-extension))
               (display-name (funcall org-ros-image-display-name-function base-filename full-filename))
               (filepath (expand-file-name
                          (file-name-concat (or org-ros-directory (file-name-directory buffer-file-name))
                                           org-ros-subdirectory
                                           full-filename))))

          (cond ((executable-find org-ros-primary-screencapture)
                 (call-process org-ros-primary-screencapture nil nil nil org-ros-primary-screencapture-switch filepath))
                ((executable-find org-ros-secondary-screencapture)
                 (call-process org-ros-secondary-screencapture nil nil nil org-ros-secondary-screencapture-switch filepath))
                ((executable-find org-ros-windows-screencapture)
                 (start-process "powershell" "*PowerShell*" "powershell.exe" "-File" (expand-file-name "./printsc.ps1" org-ros-install-directory) filepath)))

          (insert (funcall org-ros-image-link-format-function filepath display-name))
          (org-display-inline-images t t))
        (message "File created and linked..."))
    (message "You're in a not saved buffer! Save it first!")))

(provide 'org-ros)

;;; org-ros.el ends here
