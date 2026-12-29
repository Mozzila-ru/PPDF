;;; ============================================================
;;; PPDF v27-CL - Пакетный экспорт в PDF + авто-объединение
;;;               (на базе v26-CL)
;;; Команда: PPDF
;;; AutoCAD 2014+
;;; ------------------------------------------------------------
;;; v27: ориентация листа считается от реального размера бумаги
;;;      (GetPaperSize W/H), а не hardcoded 0/1.
;;;      + Третий режим ориентации "Смешанная (авто)": для каждой
;;;        рамки поворот выбирается по её габаритам (W>=H -> альбом,
;;;        W<H -> портрет). Работает во всех режимах выбора рамок.
;;;        Разноориентированные листы собираются в один PDF.
;;; v26.1: восстановлен баланс скобок, многострочные строки "\n".
;;;      + На время печати ставится PLOTROTMODE=1.
;;;      Файл сохранён в ANSI (CP1251).
;;; ------------------------------------------------------------
;;; v26-CL: правки относительно v25-CL:
;;;   + Габаритный фильтр рамок: блоки с ДРУГИМ именем, но
;;;     идентичными габаритами (в пределах допуска), теперь
;;;     попадают в печать.
;;;   + Фильтр применяется ТОЛЬКО внутри области выделения
;;;     каждого режима (полилиния / ssget / Model).
;;;   + Настройка "bboxTol" (допуск по габаритам, %), по умолч. 3.
;;;   + Настройка "strictName" (строгий поиск только по имени).
;;;   Режимы, где габаритный фильтр НЕ применяется (ручной выбор):
;;;     - S (выборочная), 1 (одна рамка)
;;; ------------------------------------------------------------
;;; v25-CL: Нормализация UCS перед печатью, восстановление UCS.
;;; ============================================================
(vl-load-com)
;;; ============================================================
;;;  v25-CL: Нормализация UCS для корректной печати окном
;;; ============================================================
(setq *PPDF-USE-WORLD-UCS* T)
(setq *PPDF-SAVED-UCS* nil)
(defun PPDF-save-ucs ()
(list (getvar "UCSORG") (getvar "UCSXDIR") (getvar "UCSYDIR") (getvar "UCSNAME"))
)
(defun PPDF-restore-ucs (saved / org xdir ydir pxn pyn)
(if saved
(progn
(setq org  (nth 0 saved)
xdir (nth 1 saved)
ydir (nth 2 saved))
(if (and org xdir ydir)
(setq pxn (list (+ (car org) (car xdir))
(+ (cadr org) (cadr xdir))
(+ (caddr org) (caddr xdir)))
pyn (list (+ (car org) (car ydir))
(+ (cadr org) (cadr ydir))
(+ (caddr org) (caddr ydir)))))
(vl-catch-all-apply
'(lambda ()
(if (and (nth 3 saved) (/= (nth 3 saved) ""))
(command "_.UCS" "_R" (nth 3 saved))
(if (and org xdir ydir)
(command "_.UCS" "_3point" org pxn pyn)
(command "_.UCS" "_W")))))
)
)
(setq *PPDF-SAVED-UCS* nil)
(princ)
)
(defun PPDF-set-world-ucs ()
(if *PPDF-USE-WORLD-UCS*
(progn
(setq *PPDF-SAVED-UCS* (PPDF-save-ucs))
(vl-catch-all-apply '(lambda () (command "_.UCS" "_W")))
*PPDF-SAVED-UCS*)
nil)
)
;;; ============================================================
;;;  v26.1: PLOTROTMODE (ориентация листа при печати)
;;;  Если в чертеже стоит 0, AutoCAD разворачивает лист по UCS -
;;;  при "развёрнутом мире" PDF выходит повёрнутым на 90.
;;;  На время печати принудительно ставим 1, потом возвращаем.
;;; ============================================================
(setq *PPDF-ROTMODE-SAVED* nil)
(defun PPDF-plotrot-push ()
(setq *PPDF-ROTMODE-SAVED*
(vl-catch-all-apply '(lambda () (getvar "PLOTROTMODE")) '()))
(vl-catch-all-apply '(lambda () (setvar "PLOTROTMODE" 1)) '())
(princ)
)
(defun PPDF-plotrot-pop ()
(if (and *PPDF-ROTMODE-SAVED*
(not (vl-catch-all-error-p *PPDF-ROTMODE-SAVED*)))
(vl-catch-all-apply
'(lambda () (setvar "PLOTROTMODE" *PPDF-ROTMODE-SAVED*)) '()))
(setq *PPDF-ROTMODE-SAVED* nil)
(princ)
)
;;; ============================================================
;;;  НИЗКОУРОВНЕВЫЕ УТИЛИТЫ
;;; ============================================================
(defun PPDF-pad-left (s n ch / res)
(setq res s)
(while (< (strlen res) n) (setq res (strcat ch res)))
res
)
(defun PPDF-cfgdir ( / d)
(setq d (strcat (getenv "APPDATA") "\\PPDF"))
(if (not (vl-file-directory-p d)) (vl-mkdir d))
d
)
(defun PPDF-cfgpath     () (strcat (PPDF-cfgdir) "\\ppdf_settings.cfg"))
(defun PPDF-dclpath     () (strcat (PPDF-cfgdir) "\\ppdf_dialog.dcl"))
(defun PPDF-setdclpath  () (strcat (PPDF-cfgdir) "\\ppdf_settings_dlg.dcl"))
(defun PPDF-donedclpath () (strcat (PPDF-cfgdir) "\\ppdf_done.dcl"))
;;; ============================================================
;;;  СЛОВАРЬ СТРОК (только RU)
;;; ============================================================
(setq *PPDF-STR*
(list
;; --- Главное окно ---
(list "title"        "PPDF v27.0 - Печать в PDF")
(list "file_label"   "Название файла:")
(list "btn_from_dwg" "Взять из DWG")
(list "prefix"       "Префикс:")
(list "suffix"       "Суффикс:")
(list "main_namebox" "Имя файла")
(list "main_afterbox" "Действия после печати")
(list "btn_print"    "П Е Ч А Т Ь")
(list "btn_settings" "НАСТРОЙКИ")
(list "btn_exit"     "ВЫХОД")
(list "open_after"   "Открыть файл после печати")
(list "open_folder"  "Открыть папку после печати")
;; --- Главное окно: перенесённые из настроек ---
(list "main_outpath"  "Папка:")
(list "main_browse"   "Обзор...")
(list "main_from_dwg" "Из DWG")
(list "main_orient"   "Ориентация")
(list "main_orient_l" "Альбомная")
(list "main_orient_p" "Портретная")
(list "main_orient_a" "Смешанная (авто)")
(list "main_sort"     "Порядок нумерации")
(list "main_sort_r"   "По строкам")
(list "main_sort_c"   "По столбцам")
(list "main_plotmode" "Режим печати")
(list "pm_poly"       "Замкнутая полилиния")
(list "pm_sel"        "Выборочная")
(list "pm_one"        "Одна рамка")
(list "pm_all"        "Все рамки чертежа")
(list "pm_win"        "Произвольный выбор рамкой")
;; --- Настройки ---
(list "set_title"     "PPDF - Настройки")
(list "set_style"     "Стиль печати")
(list "set_paper"     "Формат бумаги")
(list "set_plotter"   "Плоттер")
(list "set_scale"     "Масштаб (100=1:100, 0=Вписать):")
(list "set_mergeb"    "Режим объединения")
(list "set_m_session" "Последняя сессия")
(list "set_m_folder"  "Текущая папка")
(list "set_m_global"  "Глобально")
(list "set_srcb"      "Исходники после слияния")
(list "set_src_del"   "Удалить")
(list "set_src_arch"  "Архивировать в _merged")
;;; >>> v26: новые строки настроек
(list "set_bbox"      "Допуск габаритов рамок, %:")
(list "set_strict"    "Строгий поиск только по имени")
(list "set_ok"        "Сохранить")
(list "set_cancel"    "Отмена")
(list "set_reset"     "Сброс к умолчаниям")
;; --- Готово ---
(list "done_title"    "PPDF - Готово")
(list "done_sheets"   "Экспортировано: ")
(list "done_sheets2"  " листов.")
(list "done_file"     "Название файла:")
(list "done_folder"   "Папка:")
(list "done_btn_open" "Открыть папку")
(list "done_btn_file" "Открыть файл")
(list "done_btn_ok"   "OK")
(list "done_btn_repeat" "Повторить печать")
;; --- Сообщения ---
(list "msg_cfg_saved"   "Настройки сохранены.")
(list "msg_cfg_failed"  "Не удалось сохранить настройки.")
(list "msg_no_frames"   "Рамки не выбраны.")
(list "msg_back_to_dialog" "PPDF: возврат в главное окно.")
(list "msg_folder_no"   "Папка не задана.")
(list "msg_err_autocad" "Не удалось подключиться к AutoCAD.")
(list "msg_err_doc"     "Не удалось получить документ.")
(list "msg_err_layout"  "Не удалось получить Layout.")
(list "msg_err_plot"    "Не удалось получить объект Plot.")
(list "msg_err_plotters" "AutoCAD не вернул список плоттеров.")
(list "msg_err_media"   "Не удалось получить список форматов бумаги.")
(list "msg_err_dcl"     "Не удалось создать DCL.")
(list "msg_err_dcl_load" "Не удалось загрузить DCL.")
(list "msg_err_dlg"     "Не удалось открыть окно PPDF.")
(list "msg_err_block"   "Это не блок.")
(list "msg_err_poly"    "Граница должна быть ЗАМКНУТОЙ LWPOLYLINE.")
(list "msg_err_inside"  "Внутри полилинии ничего не найдено.")
(list "msg_err_rect"    "Не блок и не прямоугольная LWPOLYLINE (RECTANG).")
(list "msg_canceled"    "PPDF: отменено.")
(list "msg_canceled_u"  "PPDF: отменено пользователем.")
(list "msg_no_merge"    "PPDF: объединение не выполнено, PDF оставлены во временной папке.")
(list "msg_blocks_not_found" "Блоки не найдены.")
(list "msg_sample_no"   "Образец не указан.")
(list "msg_poly_no"     "Полилиния не указана.")
(list "msg_plot_set_err" "Не удалось установить плоттер:\n")
(list "msg_paper_set_err" "Не удалось установить формат: ")
(list "msg_paper_fallback" "' недоступен, использую '")
(list "msg_need_2"      "Для объединения нужно минимум два файла.")
(list "msg_dwgpath_fail" "PPDF: путь к папке DWG не определён (DWG не сохранён или папка недоступна).")
;;; >>> v26: изменено сообщение
(list "msg_win_empty"   "PPDF: в области выделения нет рамок указанного типа или габаритов.")
;; --- Приглашения в командной строке ---
(list "pr_sel_header"  "\n=== Выборочная печать (блок или прямоугольник RECTANG) ===")
(list "pr_sel_hint"    "\nКлик по рамке или прямоугольнику - отметить/снять. C - отменить последний. Enter - продолжить.")
(list "pr_sel_prompt"  "] Укажите рамку [C - отмена]: ")
(list "pr_sel_picked"  "[Отмечено: ")
(list "pr_sel_undone"  "\n[-] Отменён последний. Осталось: ")
(list "pr_sel_nothing" "\n[!] Нечего отменять.")
(list "pr_sel_bad"     "\n[!] Не блок и не прямоугольная LWPOLYLINE.")
(list "pr_sel_removed" "\n[-] Снята. Осталось: ")
(list "pr_sel_added"   "\n[+] Отмечена №")
(list "pr_one_header"  "\n=== Одна рамка ===")
(list "pr_one_prompt"  "\nУкажите рамку-блок или прямоугольник: ")
(list "pr_all_header"  "\n=== Все рамки чертежа ===")
;;; >>> v26: изменена подсказка
(list "pr_all_prompt"  "\nУкажите любую рамку для определения типа/габаритов: ")
(list "pr_poly_header" "\n=== Замкнутая полилиния ===")
(list "pr_poly_sample" "\nУкажите образец рамки-блока: ")
(list "pr_poly_prompt" "\nУкажите замкнутую полилинию-контейнер: ")
;; --- Произвольный выбор рамкой (2 шага) ---
(list "pr_win_header"    "\n=== Произвольный выбор рамкой ===")
(list "pr_win_step1"     "\nШАГ 1. Укажите ОБРАЗЕЦ рамки (клик по любому блоку-рамке).")
(list "pr_win_sample"    "\nУкажите образец рамки-блока: ")
(list "pr_win_step2"     "\nШАГ 2. Обведите область мышкой (рамка слева-направо /")
(list "pr_win_step2b"    "\nсекрамка справа-налево) или кликайте по рамкам.")
;;; >>> v26: изменена подсказка
(list "pr_win_step2c"    "\nБудут взяты блоки образца или совпадающие по габаритам.")
(list "pr_win_prompt"    "\nУкажите область и нажмите Enter: ")
(list "pr_win_status"    "PPDF: обведите рамки образца, Enter - печать, Esc - отмена")
(list "pr_win_no_pick"   "\n[!] Ничего не выбрано.")
(list "pr_win_no_block"  "\n[!] Указанный объект - не блок (INSERT).")
;;; >>> v26: изменено сообщение
(list "pr_win_no_frames" "\n[!] Среди выбранных объектов нет рамок образца или совпадающих по габаритам.")
(list "pr_win_found_pre" "\n[PPDF] Блок-образец: '")
(list "pr_win_found_mid" "'. Выбрано объектов: ")
;;; >>> v26: изменено сообщение
(list "pr_win_found_end" ", из них подходящих рамок: ")
(list "pr_start_num"   "\nНачало нумерации: ")
(list "pr_frames"      "\nРамок: ")
(list "pr_plotter"     "\nПлоттер: ")
(list "pr_paper"       "\nФормат: ")
(list "pr_plotting"    "\nПечать...")
(list "pr_win_fail"    "\n[!] Не удалось установить окно для рамки ")
(list "pr_plot_fail"   "\n[!] Ошибка печати: ")
(list "pr_merge_running" "\n[PPDF] Объединение ")
(list "pr_merge_files"   " файлов...")
(list "pr_merge_deleted" "\n[PPDF] Удалено ")
(list "pr_merge_archived" "\n[PPDF] Архивировано в ")
(list "pr_move_fail"     "\n[!] Не удалось переместить: ")
(list "pr_delete_fail"   "\n[!] Не удалось удалить: ")
(list "alert_pdftk_missing"
"pdftk.exe не найден!\nПоложите pdftk.exe в папку поддержки AutoCAD\n(например, Support\\PPDF\\)\nили в любую папку из Support File Search Path.\nПечать будет работать, объединение - нет.")
(list "alert_no_files_merge" "Нет файлов для объединения.")
(list "alert_pdftk_failed_1"
"pdftk не создал файл результата.\nКод возврата: ")
(list "alert_pdftk_failed_2" "\nstderr:\n")
(list "alert_pdftk_failed_3"
"\nПроверьте:\n- пути к файлам и папке не содержат лишних символов\n- исходные PDF не повреждены и не зашифрованы\n- в папке достаточно прав на запись")
(list "alert_empty_stderr" "(пусто)")
(list "alert_folder_missing" "Папка не существует:\n")
(list "alert_file_missing"   "Файл не найден:\n")
(list "alert_path_not_set"   "Путь к файлу не задан.")
(list "alert_paper_fail_pre" "Плоттер не вернул форматы бумаги:\n")
)
)
(defun PPDF-T (key / pair)
(setq pair (assoc key *PPDF-STR*))
(if pair (if (null (nth 1 pair)) "" (nth 1 pair)) (strcat "?" key "?"))
)
;;; ============================================================
;;;  ДЕФОЛТЫ
;;; ============================================================
(defun PPDF-defaults ()
(list
(cons "prefix"      "")
(cons "prefixUser"  "0")
(cons "suffix"      "")
(cons "outpath"     (strcat (getenv "USERPROFILE") "\\Desktop"))
(cons "styleName"   "monochrome.ctb")
(cons "paperName"   "ISO_expand_A4_(297.00_x_210.00_MM)")
(cons "plotter"     "DWG To PDF.pc3")
(cons "orient"      "Landscape")
(cons "scaleStr"    "")
(cons "plotMode"    "P")
(cons "sortMode"    "R")
(cons "mergeAuto"   "1")
(cons "openAfter"   "1")
(cons "openFolder"  "0")
(cons "mergeMode"   "SESSION")
(cons "mergeAction" "DELETE")
;;; >>> v26: новые настройки
(cons "bboxTol"     "3")
(cons "strictName"  "0")
)
)
;;; ============================================================
;;;  CFG
;;; ============================================================
(defun PPDF-load-cfg ( / f line kv key val cfg)
(setq cfg (PPDF-defaults))
(setq f (open (PPDF-cfgpath) "r"))
(if f
(progn
(while (setq line (read-line f))
(setq kv (vl-string-search "=" line))
(if kv
(progn
(setq key (substr line 1 kv))
(setq val (substr line (+ kv 2)))
(if (assoc key cfg)
(setq cfg (subst (cons key val) (assoc key cfg) cfg))
(setq cfg (append cfg (list (cons key val))))))))
(close f)))
cfg
)
(defun PPDF-save-cfg (cfg / f ok)
(setq f (open (PPDF-cfgpath) "w"))
(if f
(progn
(foreach kv cfg
(write-line (strcat (car kv) "=" (cdr kv)) f))
(close f)
(setq ok T))
(setq ok nil))
ok
)
(defun PPDF-cfg-set (cfg key val / pair)
(setq pair (assoc key cfg))
(if pair
(subst (cons key val) pair cfg)
(append cfg (list (cons key val))))
)
;;; ============================================================
;;;  ActiveX - безопасные обёртки
;;; ============================================================
(defun PPDF-safe-variant-list (value / r v)
(cond
((null value) nil)
((listp value) value)
(T
(setq r (vl-catch-all-apply
'(lambda () (vlax-variant-value value)) '()))
(if (vl-catch-all-error-p r)
nil
(progn
(setq v r)
(if (listp v)
v
(progn
(setq r (vl-catch-all-apply
'vlax-safearray->list (list v)))
(if (vl-catch-all-error-p r) nil r)))))))
)
(defun PPDF-safe-method-list (obj method / raw)
(setq raw (vl-catch-all-apply
'(lambda () (vlax-invoke-method obj method)) '()))
(if (vl-catch-all-error-p raw) nil (PPDF-safe-variant-list raw))
)
(defun PPDF-safe-get-property (obj prop / r)
(setq r (vl-catch-all-apply
'(lambda () (vlax-get-property obj prop)) '()))
(if (vl-catch-all-error-p r) nil r)
)
(defun PPDF-safe-put-property (obj prop value / r)
(setq r (vl-catch-all-apply
'(lambda () (vlax-put-property obj prop value)) '()))
(not (vl-catch-all-error-p r))
)
(defun PPDF-safe-invoke (obj method args / r)
(setq r (vl-catch-all-apply
'(lambda ()
(apply 'vlax-invoke-method
(append (list obj method) args)))
'()))
(if (vl-catch-all-error-p r) nil T)
)
(defun PPDF-safe-invoke-bool (obj method args / r)
(setq r (vl-catch-all-apply
'(lambda ()
(apply 'vlax-invoke-method
(append (list obj method) args)))
'()))
(cond
((vl-catch-all-error-p r) nil)
((null r) nil)
((eq r :vlax-false) nil)
((eq r :vlax-true)  T)
((eq r T) T)
((and (numberp r) (= r 0)) nil)
(T T))
)
(defun PPDF-refresh-layout (layout / r)
(setq r (vl-catch-all-apply
'(lambda () (vla-RefreshPlotDeviceInfo layout)) '()))
(not (vl-catch-all-error-p r))
)
;;; ============================================================
;;;  Списки плоттеров / стилей / форматов
;;; ============================================================
(defun PPDF-get-style-list (layout / lst)
(setq lst (PPDF-safe-method-list layout 'GetPlotStyleTableNames))
(if lst (cons "None (Color)" lst) (list "None (Color)"))
)
(defun PPDF-get-plotter-list (layout / lst cur)
(setq lst (PPDF-safe-method-list layout 'GetPlotDeviceNames))
(setq cur (PPDF-safe-get-property layout 'ConfigName))
(if (and cur (/= cur "") (not (member cur lst)))
(setq lst (cons cur lst)))
lst
)
(defun PPDF-only-pdf-plotters (lst / result)
(setq result nil)
(foreach plt lst
(if (and plt
(/= plt "")
(/= (strcase plt) "NONE")
(or (wcmatch (strcase plt) "*DWG TO PDF*")
(wcmatch (strcase plt) "*AUTOCAD PDF*")))
(setq result (cons plt result))))
(reverse result)
)
(defun PPDF-get-media-lists (layout / canon locale r)
(setq canon (PPDF-safe-method-list layout 'GetCanonicalMediaNames))
(if (null canon) (setq canon '()))
(setq locale
(mapcar
'(lambda (c)
(setq r (vl-catch-all-apply
'(lambda () (vla-GetLocaleMediaName layout c)) '()))
(if (or (vl-catch-all-error-p r) (null r) (= r ""))
c
r))
canon))
(list canon locale)
)
(defun PPDF-agree-media (desired available / result)
(cond
((or (null available) (null desired)) (car available))
((member desired available) desired)
((setq result (car (vl-remove-if-not
'(lambda (s) (wcmatch (strcase s) "*A4*"))
available)))
result)
((setq result (car (vl-remove-if-not
'(lambda (s) (wcmatch (strcase s) "*ISO*A4*"))
available)))
result)
((setq result (car (vl-remove-if-not
'(lambda (s) (wcmatch (strcase s) "*LETTER*"))
available)))
result)
(T (car available))
)
)
;;; ============================================================
;;;  Утилиты
;;; ============================================================
(defun PPDF-dwgname-clean ( / n)
(setq n (getvar "DWGNAME"))
(if (or (null n) (= n ""))
"Drawing"
(progn
(setq n (vl-filename-base n))
(if (or (null n) (= n "")) "Drawing" n)))
)
(defun PPDF-dwgpath-clean ( / pfx)
(setq pfx (getvar "DWGPREFIX"))
(cond
((or (null pfx) (= pfx ""))  nil)
((not (eq (type pfx) 'STR))  nil)
((> (strlen pfx) 240)        nil)
((wcmatch (strcase pfx) "*\\TEMP\\*") nil)
((wcmatch (strcase pfx) "*\\TMP\\*")  nil)
(T
(setq pfx
(vl-catch-all-apply
'(lambda () (vl-string-translate "/" "\\" pfx)) '()))
(if (vl-catch-all-error-p pfx)
nil
(progn
(while (and (> (strlen pfx) 3)
(= (substr pfx (strlen pfx) 1) "\\"))
(setq pfx (substr pfx 1 (1- (strlen pfx)))))
(cond
((wcmatch pfx "\\\\\\\\*")
(strcat pfx "\\"))
((vl-file-directory-p pfx)
(strcat pfx "\\"))
(T nil))))))
)
(defun PPDF-shortstamp ( / cd y mo d rest h mi s)
(setq cd (getvar "cdate"))
(setq y  (fix (/ cd 10000)))
(setq mo (fix (/ (- cd (* y 10000)) 100)))
(setq d  (fix (- cd (* y 10000) (* mo 100))))
(setq rest (- cd (fix cd)))
(setq h  (fix (* rest 24)))
(setq mi (fix (* (- (* rest 24) h) 60)))
(setq s  (fix (* (- (* (- (* rest 24) h) 60) mi) 60)))
(strcat
(PPDF-pad-left (itoa (rem y 100)) 2 "0")
(PPDF-pad-left (itoa d)  2 "0")
(PPDF-pad-left (itoa mo) 2 "0")
"_"
(PPDF-pad-left (itoa h)  2 "0")
(PPDF-pad-left (itoa mi) 2 "0")
(PPDF-pad-left (itoa s)  2 "0"))
)
(defun PPDF-timestamp ( / cd y mo d rest h mi)
(setq cd (getvar "cdate"))
(setq y  (fix (/ cd 10000)))
(setq mo (fix (/ (- cd (* y 10000)) 100)))
(setq d  (fix (- cd (* y 10000) (* mo 100))))
(setq rest (- cd (fix cd)))
(setq h  (fix (* rest 24)))
(setq mi (fix (* (- (* rest 24) h) 60)))
(strcat
(PPDF-pad-left (itoa y)  4 "0")
(PPDF-pad-left (itoa mo) 2 "0")
(PPDF-pad-left (itoa d)  2 "0")
"_"
(PPDF-pad-left (itoa h)  2 "0")
(PPDF-pad-left (itoa mi) 2 "0"))
)
(defun PPDF-move-file (src dst)
(if (or (null src) (null dst)) nil
(if (vl-file-rename src dst)
T
(if (vl-file-copy src dst)
(progn (vl-file-delete src) T)
nil)))
)
(defun PPDF-trim-slash (s)
(if (null s) ""
(progn
(setq s (vl-string-translate "/" "\\" s))
(while (and (> (strlen s) 3)
(= (substr s (strlen s) 1) "\\"))
(setq s (substr s 1 (1- (strlen s)))))
s)))
(defun PPDF-unique-dir (outPath baseName / candidate i found)
(setq candidate (strcat outPath baseName "\\"))
(if (not (vl-file-directory-p candidate))
candidate
(progn
(setq i 1 found nil)
(while (and (<= i 99) (null found))
(setq candidate
(strcat outPath baseName "_"
(PPDF-pad-left (itoa i) 2 "0")
"\\"))
(if (not (vl-file-directory-p candidate))
(setq found T)
(setq i (1+ i))))
(if found candidate (strcat outPath baseName "_00\\"))))
)
(defun PPDF-rmdir (dir / fso clean)
(setq clean dir)
(while (and (> (strlen clean) 3)
(or (= (substr clean (strlen clean) 1) "\\")
(= (substr clean (strlen clean) 1) "/")))
(setq clean (substr clean 1 (1- (strlen clean)))))
(if (not (vl-file-directory-p clean))
T
(progn
(setq fso (vl-catch-all-apply 'vlax-create-object
(list "Scripting.FileSystemObject")))
(if (not (vl-catch-all-error-p fso))
(progn
(vl-catch-all-apply 'vlax-invoke
(list fso 'DeleteFolder clean T))
(vl-catch-all-apply '(lambda () (vlax-release-object fso)))))
(if (and (vl-file-directory-p clean) (type acet-file-rmdir))
(vl-catch-all-apply 'acet-file-rmdir (list clean)))
(not (vl-file-directory-p clean)))))
(defun PPDF-delete-dir-rec (dir / files sub)
(if (vl-file-directory-p dir)
(progn
(setq files (vl-directory-files dir "*" 1))
(foreach f files
(vl-file-delete (strcat dir "\\" f)))
(setq sub (vl-directory-files dir "*" -1))
(foreach d sub
(if (and (/= d ".") (/= d ".."))
(PPDF-delete-dir-rec (strcat dir "\\" d))))
(PPDF-rmdir dir)))
)
;;; ============================================================
;;;  >>> v26: Сравнение двух bbox по габаритам с допуском
;;;  tol — допуск в долях (0.03 = 3%)
;;; ============================================================
(defun PPDF-bbox-similar-p (bb1 bb2 tol / w1 h1 w2 h2 dw dh)
(if (or (null bb1) (null bb2) (null tol) (<= tol 0.0))
nil
(progn
(setq w1 (abs (- (caddr bb1) (car bb1)))
h1 (abs (- (cadddr bb1) (cadr bb1)))
w2 (abs (- (caddr bb2) (car bb2)))
h2 (abs (- (cadddr bb2) (cadr bb2))))
(if (or (<= w1 0.0) (<= h1 0.0) (<= w2 0.0) (<= h2 0.0))
nil
(progn
(setq dw (/ (abs (- w1 w2)) (max w1 w2))
dh (/ (abs (- h1 h2)) (max h1 h2)))
(and (<= dw tol) (<= dh tol))))))
)
;;; ============================================================
;;;  DCL - ГЛАВНЫЙ ДИАЛОГ
;;;  >>> v27: три ориентации (альбом / портрет / смешанная)
;;; ============================================================
(defun PPDF-write-dcl (btnBold / f)
(setq f (open (PPDF-dclpath) "w"))
(if (not f) nil
(progn
(write-line "ppdf_dialog : dialog {" f)
(write-line (strcat "  label = \"" (PPDF-T "title") "\";") f)
(write-line "  : column {" f)
;; 1. Папка
(write-line "    : row {" f)
(write-line (strcat "      : edit_box { label = \"" (PPDF-T "main_outpath")
"\"; key = \"outpath\"; edit_width = 48; }") f)
(write-line (strcat "      : button { label = \"" (PPDF-T "main_browse")
"\"; key = \"click_folder\"; width = 12; }") f)
(write-line (strcat "      : button { label = \"" (PPDF-T "main_from_dwg")
"\"; key = \"click_main_from_dwg\"; width = 14; }") f)
(write-line "    }" f)
;; 2. Имя файла
(write-line (strcat "    : boxed_column { label = \"" (PPDF-T "main_namebox") "\";") f)
(write-line "      : row {" f)
(write-line (strcat "        : text { label = \"" (PPDF-T "file_label")
"\"; is_bold = true; }") f)
(write-line (strcat "        : button { label = \"" (PPDF-T "btn_from_dwg")
"\"; key = \"from_dwg\"; width = 65; }") f)
(write-line "      }" f)
(write-line (strcat "      : edit_box { label = \"" (PPDF-T "prefix")
"\"; key = \"prefix\"; edit_width = 70; }") f)
(write-line (strcat "      : edit_box { label = \"" (PPDF-T "suffix")
"\"; key = \"suffix\"; edit_width = 70; }") f)
(write-line "    }" f)
;; 3. Ориентация | Порядок нумерации
(write-line "    : row {" f)
(write-line (strcat "      : boxed_column { label = \"" (PPDF-T "main_orient")
"\"; width = 44;") f)
(write-line "        : row {" f)
(write-line "          : column {" f)
(write-line "            : image { key = \"img_land\"; width = 4; height = 3.0; }" f)
(write-line (strcat "            : radio_button { label = \"" (PPDF-T "main_orient_l")
"\"; key = \"orient_landscape\"; }") f)
(write-line "          }" f)
(write-line "          : column {" f)
(write-line "            : image { key = \"img_port\"; width = 4; height = 3.0; }" f)
(write-line (strcat "            : radio_button { label = \"" (PPDF-T "main_orient_p")
"\"; key = \"orient_portrait\"; }") f)
(write-line "          }" f)
(write-line "          : column {" f)
(write-line "            : image { key = \"img_auto\"; width = 4; height = 3.0; }" f)
(write-line (strcat "            : radio_button { label = \"" (PPDF-T "main_orient_a")
"\"; key = \"orient_auto\"; }") f)
(write-line "          }" f)
(write-line "        }" f)
(write-line "      }" f)
(write-line (strcat "      : boxed_radio_column { label = \"" (PPDF-T "main_sort")
"\"; width = 30;") f)
(write-line (strcat "        : radio_button { label = \"" (PPDF-T "main_sort_r")
"\"; key = \"sort_rows\"; }") f)
(write-line (strcat "        : radio_button { label = \"" (PPDF-T "main_sort_c")
"\"; key = \"sort_cols\"; }") f)
(write-line "      }" f)
(write-line "    }" f)
;; 4. Режим печати
(write-line (strcat "    : boxed_column { label = \"" (PPDF-T "main_plotmode") "\";") f)
(write-line "      : popup_list { key = \"plotmode\"; width = 40; }" f)
(write-line "    }" f)
;; 5. Действия после печати
(write-line (strcat "    : boxed_column { label = \"" (PPDF-T "main_afterbox") "\";") f)
(write-line "      : row {" f)
(write-line (strcat "        : toggle { label = \"" (PPDF-T "open_after")
"\"; key = \"open_after\"; }") f)
(write-line "        : spacer { width = 4; }" f)
(write-line (strcat "        : toggle { label = \"" (PPDF-T "open_folder")
"\"; key = \"open_folder\"; }") f)
(write-line "      }" f)
(write-line "    }" f)
(write-line "    spacer;" f)
;; 6. Кнопка ПЕЧАТЬ
(write-line (strcat "    : button { label = \"" (PPDF-T "btn_print")
"\"; key = \"do_print\"; width = 40; height = 4.0; is_default = true;"
(if btnBold " is_bold = true;" "")
" }") f)
(write-line "    spacer;" f)
;; 7. НАСТРОЙКИ / ВЫХОД
(write-line "    : row {" f)
(write-line (strcat "      : button { label = \"" (PPDF-T "btn_settings")
"\"; key = \"show_settings\"; width = 22; }") f)
(write-line (strcat "      : button { label = \"" (PPDF-T "btn_exit")
"\"; key = \"cancel\"; width = 14; is_cancel = true; }") f)
(write-line "    }" f)
(write-line "  }" f)
(write-line "}" f)
(close f) T))
)
;;; ============================================================
;;;  DCL - ОКНО НАСТРОЕК
;;;  >>> v26: добавлены допуск габаритов и строгий поиск
;;; ============================================================
(defun PPDF-write-settings-dcl ( / f)
  (setq f (open (PPDF-setdclpath) "w"))
  (if (not f)
    nil
    (progn
      (write-line "ppdf_settings : dialog {" f)
      (write-line (strcat "  label = \"" (PPDF-T "set_title") "\";") f)
      (write-line "  : column {" f)
      
      ;; Row with Style and Paper
      (write-line "    : row {" f)
      
      ;; Style Box
      (write-line (strcat "      : boxed_column { label = \"" (PPDF-T "set_style") "\";") f)
      (write-line "        : list_box { key = \"style\"; height = 12; width = 34; fixed_width = true; }" f)
      (write-line "      }" f) ;; Close boxed_column for style
      
      ;; Paper Box
      (write-line (strcat "      : boxed_column { label = \"" (PPDF-T "set_paper") "\";") f)
      (write-line "        : list_box { key = \"paper\"; height = 12; width = 38; fixed_width = true; }" f)
      (write-line "      }" f) ;; Close boxed_column for paper
      
      (write-line "    }" f) ;; Close row
      
      ;; Plotter Box
      (write-line (strcat "    : boxed_column { label = \"" (PPDF-T "set_plotter") "\";") f)
      (write-line "      : list_box { key = \"plotter\"; height = 8; width = 60; fixed_width = true; }" f)
      (write-line "    }" f) ;; Close boxed_column for plotter
      
      ;; Scale
      (write-line (strcat "    : edit_box { label = \"" (PPDF-T "set_scale") "\"; key = \"scale\"; edit_width = 14; }") f)
      
      ;; Bbox Tol + Strict
      (write-line "    : row {" f)
      (write-line (strcat "      : edit_box { label = \"" (PPDF-T "set_bbox") "\"; key = \"bbox_tol\"; edit_width = 14; }") f)
      (write-line "      : spacer { width = 4; }" f)
      (write-line (strcat "      : toggle { label = \"" (PPDF-T "set_strict") "\"; key = \"strict_name\"; }") f)
      (write-line "    }" f)
      
      ;; Merge Mode
      (write-line (strcat "    : boxed_radio_row { label = \"" (PPDF-T "set_mergeb") "\";") f)
      (write-line (strcat "      : radio_button { label = \"" (PPDF-T "set_m_session") "\"; key = \"mode_session\"; }") f)
      (write-line (strcat "      : radio_button { label = \"" (PPDF-T "set_m_folder") "\"; key = \"mode_folder\"; }") f)
      (write-line (strcat "      : radio_button { label = \"" (PPDF-T "set_m_global") "\"; key = \"mode_global\"; }") f)
      (write-line "    }" f)
      
      ;; Source Action
      (write-line (strcat "    : boxed_radio_row { label = \"" (PPDF-T "set_srcb") "\";") f)
      (write-line (strcat "      : radio_button { label = \"" (PPDF-T "set_src_del") "\"; key = \"src_del\"; }") f)
      (write-line (strcat "      : radio_button { label = \"" (PPDF-T "set_src_arch") "\"; key = \"src_arch\"; }") f)
      (write-line "    }" f)
      
      (write-line "    spacer;" f)
      
      ;; Buttons
      (write-line "    : row {" f)
      (write-line (strcat "      : button { label = \"" (PPDF-T "set_ok") "\"; key = \"set_save\"; width = 18; is_default = true; }") f)
      (write-line (strcat "      : button { label = \"" (PPDF-T "set_cancel") "\"; key = \"cancel\"; width = 14; is_cancel = true; }") f)
      (write-line (strcat "      : button { label = \"" (PPDF-T "set_reset") "\"; key = \"set_reset\"; width = 22; }") f)
      (write-line "    }" f)
      
      ;; Close column and dialog
      (write-line "  }" f)
      (write-line "}" f)
      (close f)
      T
    )
  )
)
;;; ============================================================
;;;  DCL - ОКНО "ГОТОВО"
;;; ============================================================
(defun PPDF-write-done-dcl (bold / f)
(setq f (open (PPDF-donedclpath) "w"))
(if (not f) nil
(progn
(write-line "ppdf_done : dialog {" f)
(write-line (strcat "  label = \"" (PPDF-T "done_title") "\";") f)
(write-line "  : column {" f)
(write-line "    : text { key = \"done_msg\"; width = 82; }" f)
(if bold
(write-line "    : text { key = \"done_file\"; width = 82; is_bold = true; }" f)
(write-line "    : text { key = \"done_file\"; width = 82; }" f))
(write-line "    : text { key = \"done_path1\"; width = 82; }" f)
(write-line "    : text { key = \"done_path2\"; width = 82; }" f)
(write-line "    : text { key = \"done_path3\"; width = 82; }" f)
(write-line "    spacer;" f)
(write-line "    : row {" f)
(write-line (strcat "      : button { label = \"" (PPDF-T "done_btn_open")
"\"; key = \"open_folder\"; width = 18; }") f)
(write-line (strcat "      : button { label = \"" (PPDF-T "done_btn_file")
"\"; key = \"open_file\"; width = 18; }") f)
(write-line (strcat "      : button { label = \"" (PPDF-T "done_btn_repeat")
"\"; key = \"repeat\"; width = 20; }") f)
(write-line (strcat "      : button { label = \"" (PPDF-T "done_btn_ok")
"\"; key = \"ok\"; width = 12; is_default = true; is_cancel = true; }") f)
(write-line "    }" f)
(write-line "  }" f)
(write-line "}" f)
(close f) T))
)
;;; ============================================================
;;;  ПОКАЗ ДИАЛОГОВ
;;; ============================================================
(defun PPDF-wrap3 (s n / rest)
(setq s (if (null s) "" s))
(cond
((<= (strlen s) n)  (list s "" ""))
((<= (strlen s) (* 2 n))
(list (substr s 1 n) (substr s (1+ n)) ""))
((<= (strlen s) (* 3 n))
(list (substr s 1 n)
(substr s (1+ n) n)
(substr s (1+ (* 2 n)))))
(T
(setq rest (substr s (1+ (- (strlen s) (- (* 2 n) 3)))))
(setq s (strcat (substr s 1 n) "..." rest))
(list (substr s 1 n)
(substr s (1+ n) n)
(substr s (1+ (* 2 n)))))))
(defun PPDF-show-done (counter filename fullpath isFile / dcl_id res
parts repeat)
(setq dcl_id -1)
(if (PPDF-write-done-dcl T)
(setq dcl_id (load_dialog (PPDF-donedclpath))))
(if (< dcl_id 0)
(progn
(PPDF-write-done-dcl nil)
(setq dcl_id (load_dialog (PPDF-donedclpath)))))
(if (>= dcl_id 0)
(progn
(if (new_dialog "ppdf_done" dcl_id)
(progn
(set_tile "done_msg"
(strcat (PPDF-T "done_sheets")
(itoa counter)
(PPDF-T "done_sheets2")))
(if (and filename isFile)
(progn
(set_tile "done_file" (strcat (PPDF-T "done_file") " " filename))
(setq parts (PPDF-wrap3 fullpath 80)))
(progn
(set_tile "done_file" (PPDF-T "done_folder"))
(setq parts (PPDF-wrap3 (if (null fullpath) "" fullpath) 80))))
(set_tile "done_path1" (nth 0 parts))
(set_tile "done_path2" (nth 1 parts))
(set_tile "done_path3" (nth 2 parts))
(if (not isFile)
(mode_tile "open_file" 1))
(action_tile "open_folder" "(done_dialog 1)")
(action_tile "open_file"   "(done_dialog 2)")
(action_tile "repeat"      "(done_dialog 3)")
(action_tile "ok"          "(done_dialog 0)")
(setq res (start_dialog)))
(setq res 0))
(unload_dialog dcl_id)
(cond
((= res 1) (PPDF-open-folder
(if isFile (vl-filename-directory fullpath) fullpath)))
((= res 2) (PPDF-open-file fullpath))
((= res 3) (setq repeat T))
(T nil))
(if repeat 'PPDF-REPEAT (if (null res) 0 res)))
0)
)
;;; ============================================================
;;;  ИКОНКИ ОРИЕНТАЦИИ
;;; ============================================================
(defun PPDF-tile-vals (keys / res)
(setq res nil)
(foreach k keys (setq res (cons (get_tile k) res)))
(reverse res)
)
(defun PPDF-draw-orient-img (key mode / w h mg aw ah bw bh bx by colFrame d x1 y1 x2 y2)
(if (> (dimx_tile key) 0)
(progn
(start_image key)
(setq w (dimx_tile key)
h (dimy_tile key))
(fill_image 0 0 w h -15)
(setq mg (max 2 (/ (min w h) 10)))
(setq aw (- w (* 2 mg))
ah (- h (* 2 mg))
bw 0
bh 0)
(if (= mode "L")
(progn
(setq bw aw
bh (/ (* bw 100) 141))
(if (> bh ah)
(setq bh ah
bw (/ (* bh 141) 100))))
(progn
(setq bh ah
bw (/ (* bh 100) 141))
(if (> bw aw)
(setq bw aw
bh (/ (* bw 141) 100)))))
(if (and (> bw 4) (> bh 4))
(progn
(setq bx (/ (- w bw) 2)
by (/ (- h bh) 2)
x1 bx
y1 by
x2 (+ bx bw)
y2 (+ by bh))
(setq d (max 3 (/ (min bw bh) 4)))
(if (> (* 2 d) (min bw bh)) (setq d (/ (min bw bh) 2)))
(setq colFrame 0)
(vector_image x1 y1 x2 y1 colFrame)
(vector_image x2 y1 x2 (- y2 d) colFrame)
(vector_image x2 (- y2 d) (- x2 d) y2 colFrame)
(vector_image (- x2 d) y2 x1 y2 colFrame)
(vector_image x1 y2 x1 y1 colFrame)
(vector_image (- x2 d) (- y2 d) x2 (- y2 d) colFrame)
(vector_image (- x2 d) (- y2 d) (- x2 d) y2 colFrame)))
(end_image)
T)))
;;; ============================================================
;;;  >>> v27: иконка смешанного режима + хелперы ориентации
;;; ============================================================
(defun PPDF-draw-auto-img (key / w h mg aw ah bw bh bx by x1 y1 x2 y2 colFrame)
(if (> (dimx_tile key) 0)
(progn
(start_image key)
(setq w (dimx_tile key) h (dimy_tile key))
(fill_image 0 0 w h -15)
(setq mg (max 2 (/ (min w h) 10))
aw (- w (* 2 mg)) ah (- h (* 2 mg))
colFrame 0)
;; левый мини-лист (альбомный)
(setq bw (/ aw 2) bh (/ (* bw 100) 141))
(if (> bh ah) (setq bh ah bw (/ (* bh 141) 100)))
(setq bx mg by (/ (- h bh) 2)
x1 bx y1 by x2 (+ bx bw) y2 (+ by bh))
(vector_image x1 y1 x2 y1 colFrame)
(vector_image x2 y1 x2 y2 colFrame)
(vector_image x2 y2 x1 y2 colFrame)
(vector_image x1 y2 x1 y1 colFrame)
;; правый мини-лист (портретный)
(setq bh ah bw (/ (* bh 100) 141))
(if (> bw (/ aw 2)) (setq bw (/ aw 2) bh (/ (* bw 141) 100)))
(setq bx (+ mg (/ aw 2)) by (/ (- h bh) 2)
x1 bx y1 by x2 (+ bx bw) y2 (+ by bh))
(vector_image x1 y1 x2 y1 colFrame)
(vector_image x2 y1 x2 y2 colFrame)
(vector_image x2 y2 x1 y2 colFrame)
(vector_image x1 y2 x1 y1 colFrame)
(end_image)
T)))
;;; PlotRotation зависит от того, альбомный или портретный формат
;;; бумаги выбран в плоттере (GetPaperSize W/H).
;;; Если W>H бумаги: Landscape=0, Portrait=1; если W<H - наоборот.
(defun PPDF-paper-landscape-p (layout / w h r)
(setq r (vl-catch-all-apply
'(lambda () (vla-GetPaperSize layout 'w 'h)) '()))
(if (vl-catch-all-error-p r)
T
(> w h))
)
(defun PPDF-rotation-for (paperLandscape wantLandscape)
(if (or (and paperLandscape wantLandscape)
(and (not paperLandscape) (not wantLandscape)))
0 1)
)
(defun PPDF-orient-from-tiles ()
(cond
((= (get_tile "orient_auto") "1") "Auto")
((= (get_tile "orient_portrait") "1") "Portrait")
(T "Landscape"))
)
;;; ============================================================
;;;  ОКНО НАСТРОЕК - сбор результата
;;;  >>> v26: добавлены bboxTol и strictName (позиции 6,7)
;;; ============================================================
(defun PPDF-settings-result (tv styleList plotterList / sIdx pIdx sMax pMax)
(setq sIdx (atoi (if (null (nth 0 tv)) "" (nth 0 tv)))
pIdx (atoi (if (null (nth 2 tv)) "" (nth 2 tv)))
sMax (1- (length styleList))
pMax (1- (length plotterList)))
(if (or (< sIdx 0) (> sIdx sMax)) (setq sIdx 0))
(if (or (< pIdx 0) (> pIdx pMax)) (setq pIdx 0))
(list
(if styleList   (nth sIdx styleList)   "")
(atoi (if (null (nth 1 tv)) "" (nth 1 tv)))
(if plotterList (nth pIdx plotterList) "")
(if (null (nth 3 tv)) "" (nth 3 tv))
(cond ((= (nth 4 tv) "1") "SESSION")
((= (nth 5 tv) "1") "GLOBAL")
(T "FOLDER"))
(if (= (nth 6 tv) "1") "ARCHIVE" "DELETE")
;;; >>> v26: допуск габаритов (строка, напр. "3")
(if (or (null (nth 7 tv)) (= (nth 7 tv) "")) "3" (nth 7 tv))
;;; >>> v26: строгий поиск ("1" или "0")
(if (= (nth 8 tv) "1") "1" "0"))
)
(defun PPDF-apply-defaults-to-tiles
(styleList canonList localeList plotterList / def p idx)
(setq def (PPDF-defaults))
(setq idx (cond ((setq p (vl-position
(cdr (assoc "styleName" def)) styleList)) p)
(T 0)))
(set_tile "style" (itoa idx))
(setq idx (cond ((setq p (vl-position
(cdr (assoc "paperName" def)) canonList)) p)
(T 0)))
(set_tile "paper" (itoa idx))
(setq idx (cond ((setq p (vl-position
(cdr (assoc "plotter" def)) plotterList)) p)
(T 0)))
(set_tile "plotter" (itoa idx))
(set_tile "scale" (cdr (assoc "scaleStr" def)))
;;; >>> v26: допуск и строгий поиск
(set_tile "bbox_tol" (cdr (assoc "bboxTol" def)))
(set_tile "strict_name" (cdr (assoc "strictName" def)))
(cond
((= (cdr (assoc "mergeMode" def)) "SESSION") (set_tile "mode_session" "1"))
((= (cdr (assoc "mergeMode" def)) "GLOBAL")  (set_tile "mode_global"  "1"))
(T                                           (set_tile "mode_folder"  "1")))
(if (= (cdr (assoc "mergeAction" def)) "ARCHIVE")
(set_tile "src_arch" "1")
(set_tile "src_del"  "1"))
(princ)
)
;;; >>> v26: добавлены параметры bboxTolStr и strictName
(defun PPDF-show-settings (styleList canonList localeList plotterList
styleName paperIdx plotterCfg
scaleStr mergeMode mergeAction
bboxTolStr strictName
/ dcl_id res p tv)
(if (PPDF-write-settings-dcl)
(progn
(setq dcl_id (load_dialog (PPDF-setdclpath)))
(if (>= dcl_id 0)
(progn
(if (new_dialog "ppdf_settings" dcl_id)
(progn
(start_list "style")
(foreach s styleList (add_list s))
(end_list)
(set_tile "style"
(itoa (cond ((setq p (vl-position styleName styleList)) p) (T 0))))
(start_list "paper")
(foreach s localeList (add_list s))
(end_list)
(set_tile "paper" (itoa paperIdx))
(start_list "plotter")
(foreach s plotterList (add_list s))
(end_list)
(set_tile "plotter"
(itoa (cond ((setq p (vl-position plotterCfg plotterList)) p) (T 0))))
(set_tile "scale" (if scaleStr scaleStr ""))
;;; >>> v26: начальные значения новых полей
(set_tile "bbox_tol" (if (or (null bboxTolStr) (= bboxTolStr "")) "3" bboxTolStr))
(set_tile "strict_name" (if (= strictName "1") "1" "0"))
(cond
((= mergeMode "SESSION") (set_tile "mode_session" "1"))
((= mergeMode "GLOBAL")  (set_tile "mode_global"  "1"))
(T                       (set_tile "mode_folder"  "1")))
(if (= mergeAction "ARCHIVE")
(set_tile "src_arch" "1")
(set_tile "src_del"  "1"))
(setq PPDF-SET-styleList   styleList)
(setq PPDF-SET-canonList   canonList)
(setq PPDF-SET-localeList  localeList)
(setq PPDF-SET-plotterList plotterList)
;;; >>> v26: добавлены "bbox_tol" и "strict_name" в tile-vals
(action_tile "set_save"
(strcat
"(setq *PPDF-TV* (PPDF-tile-vals '(\"style\" \"paper\" \"plotter\" \"scale\""
" \"mode_session\" \"mode_global\" \"src_arch\" \"bbox_tol\" \"strict_name\")))"
"(done_dialog 1)"))
(action_tile "set_reset"
"(PPDF-apply-defaults-to-tiles                    PPDF-SET-styleList PPDF-SET-canonList                    PPDF-SET-localeList PPDF-SET-plotterList)")
(action_tile "cancel"    "(done_dialog 3)")
(setq res (start_dialog)))
(setq res 0))
(unload_dialog dcl_id)
(cond
((= res 1)
(setq tv *PPDF-TV*)
;;; >>> v26: теперь ожидаем 9 элементов
(if (and tv (listp tv) (< (length tv) 9)) (setq tv nil))
(if tv
(PPDF-settings-result tv styleList plotterList)
nil))
((or (= res 3) (= res -1)) 'CANCEL)
(T nil)))
nil))
nil)
)
;;; ============================================================
;;;  Утилиты: bbox, подсветка, полилинии
;;; ============================================================
(defun PPDF-bbox (ent / obj mn mx r)
(setq obj (vlax-ename->vla-object ent))
(setq r
(vl-catch-all-apply
'(lambda ()
(vla-getboundingbox obj 'mn 'mx)
(list (vlax-safearray-get-element mn 0)
(vlax-safearray-get-element mn 1)
(vlax-safearray-get-element mx 0)
(vlax-safearray-get-element mx 1)))
'()))
(if (vl-catch-all-error-p r) nil r)
)
(defun PPDF-highlight (entList / ss)
(if entList
(progn
(setq ss (ssadd))
(foreach e entList (ssadd e ss))
(sssetfirst nil ss))
(sssetfirst nil nil))
)
(defun PPDF-effective-name (obj / r)
(setq r
(vl-catch-all-apply
'(lambda ()
(if (vlax-property-available-p obj 'EffectiveName)
(vla-get-EffectiveName obj)
(vla-get-Name obj)))
'()))
(if (vl-catch-all-error-p r) nil r)
)
(defun PPDF-lwpoly-points (ename / pair points)
(foreach pair (entget ename)
(if (= (car pair) 10)
(setq points (cons (list (cadr pair) (caddr pair)) points))))
(reverse points)
)
(defun PPDF-point-in-poly-p (pt poly / i j inside a b px py ax ay bx by)
(setq i 0 j (1- (length poly)) inside nil px (car pt) py (cadr pt))
(while (< i (length poly))
(setq a (nth i poly) b (nth j poly)
ax (car a) ay (cadr a)
bx (car b) by (cadr b))
(if (and (/= ay by)
(or (and (<= ay py) (< py by))
(and (<= by py) (< py ay)))
(< px (+ ax (* (/ (- py ay) (- by ay)) (- bx ax)))))
(setq inside (not inside)))
(setq j i i (1+ i)))
inside
)
(defun PPDF-closed-lwpoly-p (ename / d flags)
(setq d (entget ename))
(if (not (and d (= (cdr (assoc 0 d)) "LWPOLYLINE")))
nil
(progn
(setq flags (cdr (assoc 70 d)))
(if (null flags) (setq flags 0))
(= 1 (logand 1 flags))))
)
(defun PPDF-rect-lwpoly-p (ename / d flags pts n bulge)
(setq d (entget ename))
(if (not (and d (= (cdr (assoc 0 d)) "LWPOLYLINE")))
nil
(progn
(setq flags (cdr (assoc 70 d)))
(if (null flags) (setq flags 0))
(setq pts nil bulge T)
(foreach pair d
(cond
((= (car pair) 10) (setq pts (cons (cdr pair) pts)))
((= (car pair) 42)
(if (/= (cdr pair) 0.0) (setq bulge nil)))))
(setq n (length pts))
(and (= 1 (logand 1 flags))
(= n 4)
bulge)))
)
(defun PPDF-get-print-window (ent / ed typ)
(setq ed (entget ent))
(setq typ (cdr (assoc 0 ed)))
(cond
((= typ "INSERT")     (PPDF-bbox ent))
((= typ "LWPOLYLINE")
(if (PPDF-rect-lwpoly-p ent)
(PPDF-bbox ent)
nil))
(T nil))
)
;;; ============================================================
;;;  >>> v26: Сбор рамок внутри полилинии
;;;  Добавлены параметры: tol (допуск в долях), strict (T = только имя)
;;;  Порядок: сначала пространственный фильтр (внутри полилинии),
;;;  затем имя ИЛИ габариты.
;;; ============================================================
(defun PPDF-collect-inside-poly
(sampleEnt polyEnt tol strict
/ sampleObj sampleName sampleBB pts ss index
ename obj bb cx cy frames)
(setq sampleObj  (vlax-ename->vla-object sampleEnt))
(setq sampleName (strcase (PPDF-effective-name sampleObj)))
;;; >>> v26: эталонный bbox образца
(setq sampleBB   (PPDF-bbox sampleEnt))
(setq pts (PPDF-lwpoly-points polyEnt))
(setq ss (ssget "X" '((0 . "INSERT") (67 . 0) (410 . "Model"))))
(setq frames nil)
(if (and ss pts (> (length pts) 2))
(progn
(setq index 0)
(repeat (sslength ss)
(setq ename (ssname ss index))
(setq index (1+ index))
(setq obj (vlax-ename->vla-object ename))
;;; >>> v26: bbox считаем один раз
(setq bb  (PPDF-bbox ename))
(if bb
(progn
(setq cx (/ (+ (car bb) (caddr bb)) 2.0)
cy (/ (+ (cadr bb) (cadddr bb)) 2.0))
;; ШАГ 1: только внутри полилинии
(if (PPDF-point-in-poly-p (list cx cy) pts)
;; ШАГ 2: имя ИЛИ габариты (если не строгий режим)
(if (or (= (strcase (PPDF-effective-name obj)) sampleName)
(and (not strict)
(PPDF-bbox-similar-p sampleBB bb tol)))
(setq frames (cons bb frames)))))))))
(reverse frames)
)
;;; ============================================================
;;;  >>> v26: Произвольный выбор рамкой (2 шага)
;;;  Добавлены параметры: tol, strict
;;; ============================================================
(defun PPDF-select-by-window
(tol strict
/ sel sampleEnt sampleObj sampleName sampleBB ss frames idx ent
obj bb p total cnt)
(princ (PPDF-T "pr_win_header"))
;; ---------- ШАГ 1: образец ----------
(princ (PPDF-T "pr_win_step1"))
(setq sel (entsel (PPDF-T "pr_win_sample")))
(if (null sel)
(progn
(princ (PPDF-T "msg_canceled"))
nil)
(progn
(setq sampleEnt (car sel))
(if (/= (cdr (assoc 0 (entget sampleEnt))) "INSERT")
(progn
(princ (PPDF-T "pr_win_no_block"))
nil)
(progn
(setq sampleObj  (vlax-ename->vla-object sampleEnt))
(setq sampleName (strcase (PPDF-effective-name sampleObj)))
;;; >>> v26: эталонный bbox
(setq sampleBB   (PPDF-bbox sampleEnt))
(princ (strcat (PPDF-T "pr_win_found_pre")
sampleName
"'."))
;; ---------- ШАГ 2: область ----------
(princ (PPDF-T "pr_win_step2"))
(princ (PPDF-T "pr_win_step2b"))
(princ (PPDF-T "pr_win_step2c"))
(grtext -1 (PPDF-T "pr_win_status"))
(setq ss
(vl-catch-all-apply
'(lambda () (ssget))
'()))
(grtext -1 "")
(if (vl-catch-all-error-p ss)
(progn
(princ (strcat "\n[PPDF] ssget error: "
(vl-catch-all-error-message ss)))
(setq ss nil)))
(cond
((null ss)
(princ (PPDF-T "pr_win_no_pick"))
nil)
(T
(setq frames nil
total  (sslength ss)
cnt    0
idx    0)
(repeat total
(setq ent (ssname ss idx))
(setq idx (1+ idx))
(if (= (cdr (assoc 0 (entget ent))) "INSERT")
(progn
(setq obj (vlax-ename->vla-object ent))
;;; >>> v26: bbox для проверки и результата
(setq bb  (PPDF-bbox ent))
;; Имя ИЛИ габариты (если не строгий режим)
(if (and bb
(or (= (strcase (PPDF-effective-name obj)) sampleName)
(and (not strict)
(PPDF-bbox-similar-p sampleBB bb tol))))
(progn
(setq frames (append frames (list bb)))
(setq cnt (1+ cnt)))))))
(princ (strcat (PPDF-T "pr_win_found_mid")
(itoa total)
(PPDF-T "pr_win_found_end")
(itoa cnt)))
(if (= cnt 0)
(progn
(princ (PPDF-T "pr_win_no_frames"))
nil)
frames))))))))
;;; ============================================================
;;;  Задержка
;;; ============================================================
(defun PPDF-delay-ms (ms / start now elapsed)
(setq start (getvar "MILLISECS"))
(setq elapsed 0)
(while (< elapsed ms)
(setq now (getvar "MILLISECS"))
(if (< now start)
(setq elapsed ms)
(setq elapsed (- now start))))
(princ)
)
;;; ============================================================
;;;  Обзор папки / открытие
;;; ============================================================
(defun PPDF-choose-folder (start / shell folder path)
(setq path nil)
(setq shell
(vl-catch-all-apply
'(lambda () (vlax-create-object "Shell.Application")) '()))
(if (not (vl-catch-all-error-p shell))
(progn
(setq folder
(vl-catch-all-apply
'(lambda ()
(vlax-invoke-method shell 'BrowseForFolder 0
"Выберите папку" 0
(if (and start (/= start "")) start 0)))
'()))
(if (and folder (not (vl-catch-all-error-p folder)))
(setq path
(vl-catch-all-apply
'(lambda ()
(vlax-get-property
(vlax-get-property folder 'Self) 'Path))
'())))
(if (vl-catch-all-error-p path) (setq path nil))
(if (and folder (not (vl-catch-all-error-p folder)))
(vl-catch-all-apply '(lambda () (vlax-release-object folder)) '()))
(vl-catch-all-apply '(lambda () (vlax-release-object shell)) '())))
path
)
(defun PPDF-open-folder (path / p)
(if (and path (/= path ""))
(progn
(setq p (vl-string-translate "/" "\\" path))
(if (/= (substr p (strlen p)) "\\")
(setq p (strcat p "\\")))
(if (vl-file-directory-p p)
(startapp "explorer.exe" p)
(alert (strcat (PPDF-T "alert_folder_missing") p))))
(alert (PPDF-T "msg_folder_no")))
(princ)
)
(defun PPDF-open-folder-of (filePath)
(if (and filePath (/= filePath ""))
(PPDF-open-folder (vl-filename-directory filePath))
(alert (PPDF-T "alert_path_not_set")))
(princ)
)
(defun PPDF-open-file (path / sh ok)
(if (and path (/= path ""))
(progn
(setq ok (or (findfile path) (vl-file-systime path)))
(if ok
(progn
(setq sh (vl-catch-all-apply
'(lambda () (vlax-create-object "Shell.Application")) '()))
(if (not (vl-catch-all-error-p sh))
(progn
(vl-catch-all-apply
'(lambda ()
(vlax-invoke-method sh 'ShellExecute path "" "" "open" 1))
'())
(vl-catch-all-apply '(lambda () (vlax-release-object sh)) '()))
(startapp "cmd.exe"
(strcat "/c start \"\" \"" path "\"")))
T)
(progn
(alert (strcat (PPDF-T "alert_file_missing") path))
nil)))
(progn
(alert (PPDF-T "alert_path_not_set"))
nil))
)
;;; ============================================================
;;;  Имена файлов и нумерация
;;; ============================================================
(defun PPDF-file-prefix (prefix suffix / s)
(setq s prefix)
(if (and suffix (/= suffix ""))
(setq s (strcat s "_" suffix)))
s
)
(defun PPDF-max-existing
(folder prefix suffix / files fname base key rest num maxn)
(setq maxn 0)
(setq key (PPDF-file-prefix prefix suffix))
(setq files (vl-directory-files folder "*.pdf" 1))
(foreach fname files
(setq base (vl-filename-base fname))
(if (and (> (strlen base) (+ (strlen key) 1))
(= (substr base 1 (strlen key)) key)
(= (substr base (1+ (strlen key)) 1) "_"))
(progn
(setq rest (substr base (+ (strlen key) 2)))
(setq num (atoi rest))
(if (> num maxn) (setq maxn num)))))
maxn
)
(defun PPDF-max-merged
(folder prefix suffix / files fname base key rest num maxn)
(setq maxn 0)
(setq key (strcat (PPDF-file-prefix prefix suffix) "_merged_"))
(setq files (vl-directory-files folder "*.pdf" 1))
(foreach fname files
(setq base (vl-filename-base fname))
(if (and (> (strlen base) (strlen key))
(= (substr base 1 (strlen key)) key))
(progn
(setq rest (substr base (1+ (strlen key))))
(setq num (atoi rest))
(if (> num maxn) (setq maxn num)))))
maxn
)
(defun PPDF-center-x (a) (/ (+ (car a) (caddr a)) 2.0))
(defun PPDF-center-y (a) (/ (+ (cadr a) (cadddr a)) 2.0))
(defun PPDF-sort-rows (lst / avgH tolerance)
(if (> (length lst) 1)
(progn
(setq avgH
(/ (apply '+
(mapcar '(lambda (x) (abs (- (cadddr x) (cadr x)))) lst))
(float (length lst))))
(if (<= avgH 0.0) (setq avgH 1.0))
(setq tolerance (* avgH 0.55))
(vl-sort lst
'(lambda (a b)
(if (<= (abs (- (PPDF-center-y a) (PPDF-center-y b))) tolerance)
(< (PPDF-center-x a) (PPDF-center-x b))
(> (PPDF-center-y a) (PPDF-center-y b))))))
lst))
(defun PPDF-sort-cols (lst / avgW tolerance)
(if (> (length lst) 1)
(progn
(setq avgW
(/ (apply '+
(mapcar '(lambda (x) (abs (- (caddr x) (car x)))) lst))
(float (length lst))))
(if (<= avgW 0.0) (setq avgW 1.0))
(setq tolerance (* avgW 0.55))
(vl-sort lst
'(lambda (a b)
(if (<= (abs (- (PPDF-center-x a) (PPDF-center-x b))) tolerance)
(> (PPDF-center-y a) (PPDF-center-y b))
(< (PPDF-center-x a) (PPDF-center-x b))))))
lst))
(defun PPDF-sort-frames (lst mode)
(if (= mode "C") (PPDF-sort-cols lst) (PPDF-sort-rows lst))
)
;;; ============================================================
;;;  Выборочный набор (клик по рамкам) — БЕЗ ИЗМЕНЕНИЙ
;;; ============================================================
(defun PPDF-select-blocks ( / sel ent entdata picked counter continue)
(setq picked nil counter 0 continue T)
(princ (PPDF-T "pr_sel_header"))
(princ (PPDF-T "pr_sel_hint"))
(while continue
(initget "C")
(setq sel
(entsel (strcat (PPDF-T "pr_sel_picked")
(itoa counter)
(PPDF-T "pr_sel_prompt"))))
(cond
((null sel) (setq continue nil) (PPDF-highlight nil))
((= (type sel) 'STR)
(if (= sel "C")
(if picked
(progn
(setq picked (vl-remove (last picked) picked))
(setq counter (length picked))
(PPDF-highlight picked)
(princ (strcat (PPDF-T "pr_sel_undone")
(itoa counter))))
(princ (PPDF-T "pr_sel_nothing")))))
(T
(setq ent (car sel) entdata (entget ent))
(cond
((null (PPDF-get-print-window ent))
(princ (PPDF-T "pr_sel_bad")))
((member ent picked)
(setq picked (vl-remove ent picked)
counter (length picked))
(PPDF-highlight picked)
(princ (strcat (PPDF-T "pr_sel_removed")
(itoa counter))))
(T
(setq picked (append picked (list ent))
counter (length picked))
(PPDF-highlight picked)
(princ (strcat (PPDF-T "pr_sel_added")
(itoa counter))))))))
picked
)
;;; ============================================================
;;;  Восстановление Layout
;;; ============================================================
(defun PPDF-restore-layout
(layout config media rotation styleSheet plotType withStyles)
(if (and layout config (/= config ""))
(PPDF-safe-put-property layout 'ConfigName config))
(if (PPDF-refresh-layout layout)
(progn
(if (and media (/= media ""))
(PPDF-safe-put-property layout 'CanonicalMediaName media))
(if rotation
(PPDF-safe-put-property layout 'PlotRotation rotation))
(if plotType
(PPDF-safe-put-property layout 'PlotType plotType))
(if withStyles
(PPDF-safe-put-property layout 'PlotWithPlotStyles :vlax-true)
(PPDF-safe-put-property layout 'PlotWithPlotStyles :vlax-false))
(if (and styleSheet (/= styleSheet ""))
(PPDF-safe-put-property layout 'StyleSheet styleSheet))))
(princ)
)
;;; ============================================================
;;;  PDFTK
;;; ============================================================
(defun PPDF-find-pdftk ( / p)
(setq p (findfile "pdftk.exe"))
(if p p
(progn
(alert (PPDF-T "alert_pdftk_missing"))
nil))
)
(defun PPDF-run-sync (cmd / wsh wrapped raw rc)
(setq wrapped (strcat "cmd.exe /c \"" cmd "\""))
(setq wsh (vl-catch-all-apply
'(lambda () (vlax-create-object "WScript.Shell")) '()))
(if (vl-catch-all-error-p wsh)
(progn
(princ (strcat "\n[PPDF] WScript.Shell unavailable: "
(vl-catch-all-error-message wsh)))
-1)
(progn
(setq raw
(vl-catch-all-apply
'(lambda ()
(vlax-invoke-method wsh 'Run wrapped 0 :vlax-true))
'()))
(cond
((vl-catch-all-error-p raw)
(princ (strcat "\n[PPDF] Run error: "
(vl-catch-all-error-message raw)))
(setq rc -1))
((null raw) (setq rc -1))
(T
(setq rc (vl-catch-all-apply
'(lambda () (vlax-variant-value raw)) '()))
(if (vl-catch-all-error-p rc) (setq rc -1))))
(vl-catch-all-apply '(lambda () (vlax-release-object wsh)) '())
rc))
)
(defun PPDF-build-pdftk-cmd (pdftk fileList tmpFile errFile outFile / cmd)
(setq cmd (strcat "\"" pdftk "\""))
(foreach fl fileList
(setq cmd (strcat cmd " \"" fl "\"")))
(setq cmd (strcat cmd
" cat output \"" tmpFile "\""
" >\"" outFile "\""
" 2>\"" errFile "\""))
cmd
)
(defun PPDF-read-file (path / f line acc)
(setq acc "")
(if (vl-file-systime path)
(progn
(setq f (open path "r"))
(if f
(progn
(while (setq line (read-line f))
(setq acc (strcat acc line "\n")))
(close f)))))
acc
)
(defun PPDF-do-merge
(fileList outPath mergedName action
/ pdftk cmd tmpFile errFile outFile rc ok errTxt total
mergedDir src dst ts)
(if (or (null fileList) (< (length fileList) 1))
(progn (alert (PPDF-T "alert_no_files_merge")) nil)
(if (not (setq pdftk (PPDF-find-pdftk)))
nil
(progn
(setq tmpFile (strcat outPath "\\" mergedName)
errFile (strcat outPath "\\_ppdf_pdftk_err.txt")
outFile (strcat outPath "\\_ppdf_pdftk_out.txt")
total   (length fileList))
(if (vl-file-systime errFile) (vl-file-delete errFile))
(if (vl-file-systime outFile) (vl-file-delete outFile))
(if (vl-file-systime tmpFile) (vl-file-delete tmpFile))
(setq cmd (PPDF-build-pdftk-cmd pdftk fileList tmpFile errFile outFile))
(princ (strcat (PPDF-T "pr_merge_running")
(itoa total)
(PPDF-T "pr_merge_files")))
(grtext -1 (strcat "PPDF: " (itoa total) (PPDF-T "pr_merge_files")))
(setq rc (PPDF-run-sync cmd))
(grtext -1 "")
(setq ok (vl-file-systime tmpFile))
(if ok
(progn
(cond
((= action "DELETE")
(foreach fl fileList
(if (not (vl-file-delete fl))
(princ (strcat (PPDF-T "pr_delete_fail") fl))))
(princ (strcat (PPDF-T "pr_merge_deleted")
(itoa total)
(PPDF-T "pr_merge_files"))))
((= action "ARCHIVE")
(setq ts (PPDF-timestamp))
(setq mergedDir (PPDF-unique-dir outPath (strcat ts "_merged")))
(if (not (vl-file-directory-p mergedDir))
(vl-mkdir mergedDir))
(foreach fl fileList
(setq src fl
dst (strcat mergedDir (vl-filename-base fl) ".pdf"))
(if (vl-file-systime dst)
(setq dst (strcat mergedDir
(vl-filename-base fl)
"_" ts ".pdf")))
(if (not (PPDF-move-file src dst))
(princ (strcat (PPDF-T "pr_move_fail") fl))))
(princ (strcat (PPDF-T "pr_merge_archived") mergedDir))))
(if (vl-file-systime errFile) (vl-file-delete errFile))
(if (vl-file-systime outFile) (vl-file-delete outFile))
tmpFile)
(progn
(setq errTxt (PPDF-read-file errFile))
(if (vl-file-systime errFile) (vl-file-delete errFile))
(if (vl-file-systime outFile) (vl-file-delete outFile))
(alert
(strcat
(PPDF-T "alert_pdftk_failed_1")
(itoa rc)
(PPDF-T "alert_pdftk_failed_2")
(if (= errTxt "") (PPDF-T "alert_empty_stderr") errTxt)
(PPDF-T "alert_pdftk_failed_3")))
nil)))))
)
;;; ============================================================
;;;  Хелпер аварийного выхода
;;; ============================================================
(defun PPDF-abort (alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot oldCmdecho oldError msg)
(if *PPDF-SAVED-UCS* (PPDF-restore-ucs *PPDF-SAVED-UCS*))
(PPDF-restore-layout alayout originalPlotter originalMedia
originalRotation originalStyleSheet originalPlotType originalWithStyles)
(if oldBgPlot  (setvar "BACKGROUNDPLOT" oldBgPlot))
(if oldCmdecho (setvar "CMDECHO" oldCmdecho))
(PPDF-plotrot-pop)
(setq *PPDF-ABORT-MSG* msg)
(if msg (alert msg))
(setq *error* oldError)
(princ)
(exit)
)
;;; ============================================================
;;;  ГЛАВНАЯ КОМАНДА
;;;  >>> v26: добавлены локальные переменные
;;;  bboxTolStr bboxTol strictName isStrict sampleBB
;;;  >>> v27: + paperLandscape
;;; ============================================================
(defun c:PPDF ( /
cfg adoc acad alayout aplot
styleList plotterList filteredPlotterList
mediaLists canonList localeList
prefix suffix outpath
styleName paperCanon paperIdx
plotterCfg orientCfg scaleStr plotMode sortMode
mergeMode mergeAction
mergeAuto openAfter openFolder prefixUser
useFit scaleVal styleSheet paperSize
dcl_id dResult
frameList counter i ent ss sel
pt1 pt2 fname
pickedList p
originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
currentPlotter blockName
sampleEnt polyEnt
oldBgPlot oldCmdecho
oldError
*error* errMsg
printedFiles doneRes mergedResult
finalFile
tmpDir tmpDirName
maxSheet maxMerged mergedName counterStr
settingsRes res_l
again caught errText
;;; >>> v26: новые переменные
bboxTolStr bboxTol strictName isStrict sampleBB
;;; >>> v27: ориентация бумаги
paperLandscape
)
(vl-load-com)
(setq oldError *error*)
(defun *error* (msg)
(if *PPDF-SAVED-UCS* (PPDF-restore-ucs *PPDF-SAVED-UCS*))
(PPDF-plotrot-pop)
(if oldBgPlot  (setvar "BACKGROUNDPLOT" oldBgPlot))
(if oldCmdecho (setvar "CMDECHO" oldCmdecho))
(if (and alayout originalPlotter)
(PPDF-restore-layout alayout
originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles))
(grtext -1 "")
(if (and msg
(not (wcmatch (strcase msg)
"*CANCEL*,*QUIT*,*EXIT*")))
(princ (strcat "\nPPDF error: " msg))
(princ "\nPPDF interrupted."))
(setq *error* oldError)
(princ)
)
(setq oldBgPlot  (getvar "BACKGROUNDPLOT"))
(setq oldCmdecho (getvar "CMDECHO"))
(setq acad (vl-catch-all-apply
'(lambda () (vlax-get-acad-object)) '()))
(if (vl-catch-all-error-p acad)
(PPDF-abort nil nil nil nil nil nil nil oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_autocad")))
(setq adoc (vl-catch-all-apply
'(lambda () (vla-get-ActiveDocument acad)) '()))
(if (vl-catch-all-error-p adoc)
(PPDF-abort nil nil nil nil nil nil nil oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_doc")))
(setq alayout (vl-catch-all-apply
'(lambda () (vla-get-ActiveLayout adoc)) '()))
(if (vl-catch-all-error-p alayout)
(PPDF-abort nil nil nil nil nil nil nil oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_layout")))
(setq aplot (vl-catch-all-apply
'(lambda () (vla-get-Plot adoc)) '()))
(if (vl-catch-all-error-p aplot)
(PPDF-abort alayout nil nil nil nil nil nil oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_plot")))
(setq originalPlotter    (PPDF-safe-get-property alayout 'ConfigName))
(setq originalMedia      (PPDF-safe-get-property alayout 'CanonicalMediaName))
(setq originalRotation   (PPDF-safe-get-property alayout 'PlotRotation))
(setq originalStyleSheet (PPDF-safe-get-property alayout 'StyleSheet))
(setq originalPlotType   (PPDF-safe-get-property alayout 'PlotType))
(setq originalWithStyles (PPDF-safe-get-property alayout 'PlotWithPlotStyles))
(PPDF-refresh-layout alayout)
(setq cfg (PPDF-load-cfg))
(setq prefix      (cdr (assoc "prefix"      cfg)))
(setq prefixUser  (cdr (assoc "prefixUser"  cfg)))
(setq suffix      (cdr (assoc "suffix"      cfg)))
(setq outpath     (cdr (assoc "outpath"     cfg)))
(setq styleName   (cdr (assoc "styleName"   cfg)))
(setq paperCanon  (cdr (assoc "paperName"   cfg)))
(setq plotterCfg  (cdr (assoc "plotter"     cfg)))
(setq orientCfg   (cdr (assoc "orient"      cfg)))
(setq scaleStr    (cdr (assoc "scaleStr"    cfg)))
(setq plotMode    (cdr (assoc "plotMode"    cfg)))
(setq sortMode    (cdr (assoc "sortMode"    cfg)))
(setq mergeAuto   (cdr (assoc "mergeAuto"   cfg)))
(setq openAfter   (cdr (assoc "openAfter"   cfg)))
(setq openFolder  (cdr (assoc "openFolder"  cfg)))
(setq mergeMode   (cdr (assoc "mergeMode"   cfg)))
(setq mergeAction (cdr (assoc "mergeAction" cfg)))
;;; >>> v26: загрузка новых настроек
(setq bboxTolStr  (cdr (assoc "bboxTol"    cfg)))
(setq strictName  (cdr (assoc "strictName" cfg)))
(if (or (null prefixUser)  (= prefixUser ""))  (setq prefixUser  "0"))
(if (or (null plotMode)    (= plotMode ""))    (setq plotMode    "P"))
(if (or (null mergeAuto)   (= mergeAuto ""))   (setq mergeAuto   "1"))
(if (or (null openAfter)   (= openAfter ""))   (setq openAfter   "1"))
(if (or (null openFolder)  (= openFolder ""))  (setq openFolder  "0"))
(if (or (null mergeMode)   (= mergeMode ""))   (setq mergeMode   "SESSION"))
(if (or (null mergeAction) (= mergeAction "")) (setq mergeAction "DELETE"))
;;; >>> v26: дефолты для новых настроек
(if (or (null bboxTolStr) (= bboxTolStr ""))   (setq bboxTolStr  "3"))
(if (or (null strictName) (= strictName ""))   (setq strictName  "0"))
;;; >>> v27: нормализация ориентации из конфига
(if (not (member orientCfg '("Landscape" "Portrait" "Auto")))
(setq orientCfg "Landscape"))
(if (= prefixUser "0")
(setq prefix (PPDF-dwgname-clean)))
(if (or (null prefix) (= prefix ""))
(setq prefix (PPDF-dwgname-clean)))
(setq styleList   (PPDF-get-style-list alayout))
(setq plotterList (PPDF-get-plotter-list alayout))
(if (null plotterList)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_plotters")))
(setq filteredPlotterList (PPDF-only-pdf-plotters plotterList))
(if filteredPlotterList
(setq plotterList filteredPlotterList)
(princ "\n[PPDF] DWG To PDF* not found, showing all."))
(setq currentPlotter originalPlotter)
(if (or (null currentPlotter) (= currentPlotter "")
(not (member currentPlotter plotterList)))
(setq currentPlotter (car plotterList)))
(if (and currentPlotter originalPlotter
(/= currentPlotter originalPlotter))
(progn
(PPDF-safe-put-property alayout 'ConfigName currentPlotter)
(PPDF-refresh-layout alayout)))
(setq mediaLists (PPDF-get-media-lists alayout))
(setq canonList  (car mediaLists))
(setq localeList (cadr mediaLists))
(if (or (null canonList) (= (length canonList) 0))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_media")))
(if (not (member plotterCfg plotterList))
(setq plotterCfg currentPlotter))
(setq paperIdx (vl-position paperCanon canonList))
(if (null paperIdx)
(progn
(setq paperCanon (PPDF-agree-media paperCanon canonList))
(setq paperIdx (cond ((setq p (vl-position paperCanon canonList)) p) (T 0)))
(setq paperCanon (nth paperIdx canonList))))
(if (not (PPDF-write-dcl T))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_dcl")))
(setq again T)
(while again
(setq again nil)
(setq *PPDF-ABORT-MSG* nil)
;; ---------- Главное окно ----------
(setq dResult 2)
(setq PPDF-DLG-prefix nil PPDF-DLG-suffix nil PPDF-DLG-open nil
PPDF-DLG-openfolder nil PPDF-DLG-outpath nil
PPDF-DLG-orient nil PPDF-DLG-sort nil PPDF-DLG-plotmode nil)
(while (>= dResult 2)
(setq dcl_id -1)
(if (PPDF-write-dcl T)
(setq dcl_id (load_dialog (PPDF-dclpath))))
(if (< dcl_id 0)
(progn
(PPDF-write-dcl nil)
(setq dcl_id (load_dialog (PPDF-dclpath)))))
(if (< dcl_id 0)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_dcl_load")))
(if (not (new_dialog "ppdf_dialog" dcl_id))
(progn
(unload_dialog dcl_id)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot oldCmdecho oldError
(PPDF-T "msg_err_dlg"))))
;; Заполнение полей
(set_tile "outpath" (if outpath outpath ""))
(set_tile "prefix" (if prefix prefix ""))
(set_tile "suffix" (if suffix suffix ""))
(set_tile "open_after"  (if (= openAfter  "1") "1" "0"))
(set_tile "open_folder" (if (= openFolder "1") "1" "0"))
;;; >>> v27: три ориентации
(set_tile "orient_landscape" (if (= orientCfg "Landscape") "1" "0"))
(set_tile "orient_portrait"  (if (= orientCfg "Portrait")  "1" "0"))
(set_tile "orient_auto"      (if (= orientCfg "Auto")      "1" "0"))
(if (= sortMode "C")
(progn
(set_tile "sort_cols" "1")
(set_tile "sort_rows" "0"))
(progn
(set_tile "sort_rows" "1")
(set_tile "sort_cols" "0")))
(start_list "plotmode")
(add_list (PPDF-T "pm_poly"))
(add_list (PPDF-T "pm_sel"))
(add_list (PPDF-T "pm_one"))
(add_list (PPDF-T "pm_all"))
(add_list (PPDF-T "pm_win"))
(end_list)
(set_tile "plotmode"
(cond
((= plotMode "S") "1")
((= plotMode "1") "2")
((= plotMode "A") "3")
((= plotMode "W") "4")
(T "0")))
(PPDF-draw-orient-img "img_land" "L")
(PPDF-draw-orient-img "img_port" "P")
(PPDF-draw-auto-img "img_auto")
(action_tile "from_dwg"
"(set_tile \"prefix\" (PPDF-dwgname-clean))")
(action_tile "click_main_from_dwg"
"(setq dwgp (PPDF-dwgpath-clean))          (setq PPDF-FROM-DWG-FAIL (null dwgp))          (if dwgp (set_tile \"outpath\" dwgp))")
(action_tile "click_folder"
"(setq sel (PPDF-choose-folder (get_tile \"outpath\")))          (if (and sel (/= sel \"\")) (set_tile \"outpath\" sel))")
;;; >>> v27: три радио ориентации
(action_tile "orient_landscape"
"(set_tile \"orient_landscape\" \"1\") (set_tile \"orient_portrait\" \"0\") (set_tile \"orient_auto\" \"0\")")
(action_tile "orient_portrait"
"(set_tile \"orient_portrait\" \"1\") (set_tile \"orient_landscape\" \"0\") (set_tile \"orient_auto\" \"0\")")
(action_tile "orient_auto"
"(set_tile \"orient_auto\" \"1\") (set_tile \"orient_landscape\" \"0\") (set_tile \"orient_portrait\" \"0\")")
(action_tile "sort_rows"
"(set_tile \"sort_rows\" \"1\") (set_tile \"sort_cols\" \"0\")")
(action_tile "sort_cols"
"(set_tile \"sort_cols\" \"1\") (set_tile \"sort_rows\" \"0\")")
(action_tile "show_settings"
"(setq PPDF-DLG-prefix (get_tile \"prefix\"))          (setq PPDF-DLG-suffix (get_tile \"suffix\"))          (setq PPDF-DLG-open (get_tile \"open_after\"))          (setq PPDF-DLG-openfolder (get_tile \"open_folder\"))          (setq PPDF-DLG-outpath (get_tile \"outpath\"))          (setq PPDF-DLG-orient (PPDF-orient-from-tiles))          (setq PPDF-DLG-sort   (get_tile \"sort_cols\"))          (setq PPDF-DLG-plotmode (get_tile \"plotmode\"))          (done_dialog 4)")
(action_tile "do_print"
"(setq PPDF-DLG-prefix (get_tile \"prefix\"))          (setq PPDF-DLG-suffix (get_tile \"suffix\"))          (setq PPDF-DLG-open (get_tile \"open_after\"))          (setq PPDF-DLG-openfolder (get_tile \"open_folder\"))          (setq PPDF-DLG-outpath (get_tile \"outpath\"))          (setq PPDF-DLG-orient (PPDF-orient-from-tiles))          (setq PPDF-DLG-sort   (get_tile \"sort_cols\"))          (setq PPDF-DLG-plotmode (get_tile \"plotmode\"))          (done_dialog 1)")
(action_tile "cancel"        "(done_dialog 0)")
(setq dResult (start_dialog))
(unload_dialog dcl_id)
(if PPDF-FROM-DWG-FAIL
(progn
(setq PPDF-FROM-DWG-FAIL nil)
(princ (strcat "\n" (PPDF-T "msg_dwgpath_fail")))))
(if PPDF-DLG-prefix (setq prefix PPDF-DLG-prefix))
(if PPDF-DLG-suffix (setq suffix PPDF-DLG-suffix))
(if PPDF-DLG-open
(setq openAfter (if (= PPDF-DLG-open "1") "1" "0")))
(if PPDF-DLG-openfolder
(setq openFolder (if (= PPDF-DLG-openfolder "1") "1" "0")))
(if (and PPDF-DLG-outpath (/= PPDF-DLG-outpath ""))
(setq outpath PPDF-DLG-outpath))
;;; >>> v27: orient теперь строка Landscape/Portrait/Auto
(if PPDF-DLG-orient (setq orientCfg PPDF-DLG-orient))
(if PPDF-DLG-sort
(setq sortMode (if (= PPDF-DLG-sort "1") "C" "R")))
(if PPDF-DLG-plotmode
(setq plotMode
(cond
((= PPDF-DLG-plotmode "1") "S")
((= PPDF-DLG-plotmode "2") "1")
((= PPDF-DLG-plotmode "3") "A")
((= PPDF-DLG-plotmode "4") "W")
(T "P"))))
(cond
((= dResult 4)
(setq PPDF-FROM-DWG-FAIL nil)
;;; >>> v26: передаём bboxTolStr и strictName в настройки
(setq settingsRes
(PPDF-show-settings styleList canonList localeList plotterList
styleName paperIdx plotterCfg
scaleStr mergeMode mergeAction
bboxTolStr strictName))
(cond
((eq settingsRes 'CANCEL) nil)
((listp settingsRes)
(setq styleName   (nth 0 settingsRes))
(setq paperIdx    (nth 1 settingsRes))
(setq paperCanon  (nth paperIdx canonList))
(setq plotterCfg  (nth 2 settingsRes))
(setq scaleStr    (nth 3 settingsRes))
(setq mergeMode   (nth 4 settingsRes))
(setq mergeAction (nth 5 settingsRes))
;;; >>> v26: читаем новые настройки из результата
(setq bboxTolStr  (nth 6 settingsRes))
(setq strictName  (nth 7 settingsRes))
(setq cfg (PPDF-load-cfg))
(setq cfg (PPDF-cfg-set cfg "styleName"   styleName))
(setq cfg (PPDF-cfg-set cfg "paperName"   paperCanon))
(setq cfg (PPDF-cfg-set cfg "plotter"     plotterCfg))
(setq cfg (PPDF-cfg-set cfg "scaleStr"    scaleStr))
(setq cfg (PPDF-cfg-set cfg "mergeMode"   mergeMode))
(setq cfg (PPDF-cfg-set cfg "mergeAction" mergeAction))
;;; >>> v26: сохраняем новые настройки
(setq cfg (PPDF-cfg-set cfg "bboxTol"    bboxTolStr))
(setq cfg (PPDF-cfg-set cfg "strictName" strictName))
(PPDF-save-cfg cfg))
(T nil))
(setq dResult 2))
(T nil)))
(cond
((or (= dResult 0) (= dResult -1))
(PPDF-restore-layout alayout originalPlotter originalMedia
originalRotation originalStyleSheet originalPlotType originalWithStyles)
(if oldBgPlot  (setvar "BACKGROUNDPLOT" oldBgPlot))
(if oldCmdecho (setvar "CMDECHO" oldCmdecho))
(setq *error* oldError)
(princ (strcat "\n" (PPDF-T "msg_canceled")))
(princ)
(exit))
(T
(setq caught
(vl-catch-all-apply
'(lambda ()
(setq prefix (if (null PPDF-DLG-prefix) "" PPDF-DLG-prefix))
(setq suffix (if (null PPDF-DLG-suffix) "" PPDF-DLG-suffix))
(setq openAfter  (if (= PPDF-DLG-open "1") "1" "0"))
(setq openFolder (if (= PPDF-DLG-openfolder "1") "1" "0"))
(if (and PPDF-DLG-outpath (/= PPDF-DLG-outpath ""))
(setq outpath PPDF-DLG-outpath))
;;; >>> v27: orient строка
(if PPDF-DLG-orient (setq orientCfg PPDF-DLG-orient))
(if PPDF-DLG-sort
(setq sortMode (if (= PPDF-DLG-sort "1") "C" "R")))
(if PPDF-DLG-plotmode
(setq plotMode
(cond
((= PPDF-DLG-plotmode "1") "S")
((= PPDF-DLG-plotmode "2") "1")
((= PPDF-DLG-plotmode "3") "A")
((= PPDF-DLG-plotmode "4") "W")
(T "P"))))
(if (or (null prefix) (= prefix ""))
(setq prefix (PPDF-dwgname-clean)))
(if (null suffix) (setq suffix ""))
(setq cfg (PPDF-load-cfg))
(if (not (equal prefix (cdr (assoc "prefix" cfg))))
(progn
(setq cfg (PPDF-cfg-set cfg "prefixUser" "1"))
(setq cfg (PPDF-cfg-set cfg "prefix" prefix))))
(setq cfg (PPDF-cfg-set cfg "suffix" suffix))
(setq cfg (PPDF-cfg-set cfg "openAfter"  openAfter))
(setq cfg (PPDF-cfg-set cfg "openFolder" openFolder))
(setq cfg (PPDF-cfg-set cfg "outpath"     outpath))
(setq cfg (PPDF-cfg-set cfg "orient"      orientCfg))
(setq cfg (PPDF-cfg-set cfg "sortMode"    sortMode))
(setq cfg (PPDF-cfg-set cfg "plotMode"    plotMode))
(PPDF-save-cfg cfg)
(if (or (null outpath) (= outpath ""))
(setq outpath (strcat (getenv "USERPROFILE") "\\Desktop")))
(setq outpath (vl-string-translate "/" "\\" outpath))
(if (/= (substr outpath (strlen outpath)) "\\")
(setq outpath (strcat outpath "\\")))
(if (not (vl-file-directory-p outpath)) (vl-mkdir outpath))
(if (or (= scaleStr "") (= scaleStr "0")
(= (strcase scaleStr) "F") (= (strcase scaleStr) "FIT"))
(progn (setq useFit T) (setq scaleVal 0.0))
(progn
(setq useFit nil)
(setq scaleVal (atof scaleStr))
(if (<= scaleVal 0.0) (setq useFit T))))
(setq styleSheet
(if (or (= styleName "") (= styleName "None (Color)"))
"" styleName))
;;; >>> v26: вычисляем допуск и флаг строгого режима
(setq bboxTol (/ (atof bboxTolStr) 100.0))
(if (or (null bboxTol) (<= bboxTol 0.0)) (setq bboxTol 0.03))
(setq isStrict (= strictName "1"))
(setvar "BACKGROUNDPLOT" 0)
(setvar "CMDECHO" 0)
(if (not (PPDF-safe-put-property alayout 'ConfigName plotterCfg))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError
(strcat (PPDF-T "msg_plot_set_err") plotterCfg)))
(PPDF-refresh-layout alayout)
(setq mediaLists (PPDF-get-media-lists alayout))
(setq canonList  (car mediaLists))
(setq localeList (cadr mediaLists))
(if (or (null canonList) (= (length canonList) 0))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError
(strcat (PPDF-T "alert_paper_fail_pre") plotterCfg)))
(setq paperIdx (vl-position paperCanon canonList))
(if (null paperIdx)
(progn
(setq paperSize (PPDF-agree-media paperCanon canonList))
(setq paperIdx (cond ((setq p (vl-position paperSize canonList)) p) (T 0)))
(setq paperCanon paperSize)))
(setq paperSize (nth paperIdx canonList))
(if (/= paperSize paperCanon)
(princ (strcat "\n[PPDF] "
(PPDF-T "pr_paper")
" '"
paperCanon
(PPDF-T "msg_paper_fallback")
paperSize
"'.")))
(setq paperCanon paperSize)
(if (not (PPDF-safe-put-property alayout 'CanonicalMediaName paperCanon))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError
(strcat (PPDF-T "msg_paper_set_err") paperCanon)))
;;; >>> v27: поворот от реального W/H листа; Auto - per-frame ниже
(setq paperLandscape (PPDF-paper-landscape-p alayout))
(if (/= orientCfg "Auto")
(PPDF-safe-put-property alayout 'PlotRotation
(PPDF-rotation-for paperLandscape (= orientCfg "Landscape"))))
(PPDF-safe-put-property alayout 'CenterPlot         :vlax-true)
(PPDF-safe-put-property alayout 'PlotWithLineweights :vlax-true)
(if (/= styleSheet "")
(progn
(PPDF-safe-put-property alayout 'PlotWithPlotStyles :vlax-true)
(if (not (PPDF-safe-put-property alayout 'StyleSheet styleSheet))
(princ (strcat "\n[!] Could not set style: " styleSheet))))
(PPDF-safe-put-property alayout 'PlotWithPlotStyles :vlax-false))
(if useFit
(progn
(PPDF-safe-put-property alayout 'UseStandardScale :vlax-true)
(PPDF-safe-put-property alayout 'StandardScale 0))
(progn
(PPDF-safe-put-property alayout 'UseStandardScale :vlax-false)
(PPDF-safe-invoke alayout 'SetCustomScale (list 1.0 scaleVal))))
(PPDF-safe-put-property alayout 'PlotType 4)
(setq frameList nil counter 0 printedFiles nil)
(cond
;; ===== Режим S: выборочная — БЕЗ габаритного фильтра =====
((= plotMode "S")
(setq pickedList (PPDF-select-blocks))
(if (or (null pickedList) (= (length pickedList) 0))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_no_frames")))
(foreach e pickedList
(setq p (PPDF-get-print-window e))
(if p (setq frameList (append frameList (list p)))))
(setq counter (length frameList)))
;; ===== Режим 1: одна рамка — БЕЗ габаритного фильтра =====
((= plotMode "1")
(princ (PPDF-T "pr_one_header"))
(princ (PPDF-T "pr_one_prompt"))
(setq sel (entsel ""))
(if (null sel)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_canceled")))
(setq ent (car sel))
(setq p (PPDF-get-print-window ent))
(if (null p)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_err_rect")))
(setq frameList (list p))
(setq counter (length frameList)))
;; ===== >>> v26: Режим A: все рамки — с габаритным фильтром =====
((= plotMode "A")
(princ (PPDF-T "pr_all_header"))
(princ (PPDF-T "pr_all_prompt"))
(setq sel (entsel ""))
(if (null sel)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_canceled")))
(setq ent (car sel))
(if (/= (cdr (assoc 0 (entget ent))) "INSERT")
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_err_block")))
(setq blockName (strcase (PPDF-effective-name
(vlax-ename->vla-object ent))))
;;; >>> v26: эталонный bbox образца
(setq sampleBB  (PPDF-bbox ent))
(setq ss (ssget "X" '((0 . "INSERT") (67 . 0) (410 . "Model"))))
(setq frameList nil)
(if ss
(progn
(setq i 0)
(repeat (sslength ss)
(setq ent (ssname ss i))
(setq i (1+ i))
;;; >>> v26: bbox для проверки и результата
(setq p (PPDF-bbox ent))
(if p
(if (or (= (strcase (PPDF-effective-name
(vlax-ename->vla-object ent)))
blockName)
(and (not isStrict)
sampleBB
(PPDF-bbox-similar-p sampleBB p bboxTol)))
(setq frameList (append frameList (list p))))))))
(if (null frameList)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_blocks_not_found")))
(setq counter (length frameList)))
;; ===== >>> v26: Режим P: полилиния — с габаритным фильтром =====
((= plotMode "P")
(princ (PPDF-T "pr_poly_header"))
(princ (PPDF-T "pr_poly_sample"))
(setq sel (entsel ""))
(if (null sel)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_sample_no")))
(setq sampleEnt (car sel))
(if (/= (cdr (assoc 0 (entget sampleEnt))) "INSERT")
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_err_block")))
(princ (PPDF-T "pr_poly_prompt"))
(setq sel (entsel ""))
(if (null sel)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_poly_no")))
(setq polyEnt (car sel))
(if (not (PPDF-closed-lwpoly-p polyEnt))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_err_poly")))
;;; >>> v26: передаём bboxTol и isStrict
(setq frameList (PPDF-collect-inside-poly sampleEnt polyEnt bboxTol isStrict))
(if (or (null frameList) (= (length frameList) 0))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_err_inside")))
(setq counter (length frameList)))
;; ===== >>> v26: Режим W: рамкой — с габаритным фильтром =====
((= plotMode "W")
;;; >>> v26: передаём bboxTol и isStrict
(setq frameList (PPDF-select-by-window bboxTol isStrict))
(if (or (null frameList) (= (length frameList) 0))
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_win_empty")))
(setq counter (length frameList))))
(if (= counter 0)
(PPDF-abort alayout originalPlotter originalMedia originalRotation
originalStyleSheet originalPlotType originalWithStyles
oldBgPlot 1 oldError (PPDF-T "msg_no_frames")))
(setq frameList (PPDF-sort-frames frameList sortMode))
(if (= mergeAuto "1")
(progn
(setq tmpDirName (strcat (PPDF-dwgname-clean) "_" (PPDF-shortstamp)))
(setq tmpDir (PPDF-unique-dir outpath tmpDirName))
(if (not (vl-file-directory-p tmpDir)) (vl-mkdir tmpDir)))
(setq tmpDir outpath))
(setq maxSheet (PPDF-max-existing tmpDir prefix suffix))
(setq counter (length frameList))
(princ
(strcat (PPDF-T "pr_start_num")
(PPDF-pad-left (itoa (1+ maxSheet)) 3 "0")
(PPDF-T "pr_frames")
(itoa counter)
(PPDF-T "pr_plotter")
plotterCfg
(PPDF-T "pr_paper")
paperCanon
(PPDF-T "pr_plotting")))
(if (and *PPDF-USE-WORLD-UCS* (null *PPDF-SAVED-UCS*))
(PPDF-set-world-ucs))
;;; v26.1: лист не должен разворачиваться по UCS
(PPDF-plotrot-push)
(setq i 0)
(foreach frame frameList
(setq pt1 (vlax-make-safearray vlax-vbdouble '(0 . 1)))
(vlax-safearray-put-element pt1 0 (car frame))
(vlax-safearray-put-element pt1 1 (cadr frame))
(setq pt2 (vlax-make-safearray vlax-vbdouble '(0 . 1)))
(vlax-safearray-put-element pt2 0 (caddr frame))
(vlax-safearray-put-element pt2 1 (cadddr frame))
(if (not (PPDF-safe-invoke alayout 'SetWindowToPlot (list pt1 pt2)))
(princ (strcat (PPDF-T "pr_win_fail") (itoa (1+ i))))
(progn
;;; >>> v27: смешанный режим - ориентация по габаритам рамки
(if (= orientCfg "Auto")
(PPDF-safe-put-property alayout 'PlotRotation
(PPDF-rotation-for paperLandscape
(>= (- (caddr frame) (car frame))
(- (cadddr frame) (cadr frame))))))
(setq fname
(strcat tmpDir
(PPDF-file-prefix prefix suffix) "_"
(PPDF-pad-left (itoa (+ maxSheet 1 i)) 3 "0")
".pdf"))
(if (PPDF-safe-invoke-bool aplot 'PlotToFile (list fname))
(progn
(setq printedFiles (cons fname printedFiles))
(grtext -1 (strcat "PPDF: " (itoa (1+ i)) "/" (itoa counter))))
(princ (strcat (PPDF-T "pr_plot_fail") fname)))))
(setq i (1+ i)))
(if *PPDF-SAVED-UCS* (PPDF-restore-ucs *PPDF-SAVED-UCS*))
(PPDF-plotrot-pop)
(grtext -1 "")
(setvar "BACKGROUNDPLOT" oldBgPlot)
(setvar "CMDECHO" oldCmdecho)
(PPDF-restore-layout alayout originalPlotter originalMedia
originalRotation originalStyleSheet originalPlotType originalWithStyles)
(setq printedFiles (reverse printedFiles))
(setq mergedResult nil)
(setq finalFile nil)
(if printedFiles
(progn
(setq maxMerged (PPDF-max-merged outpath prefix suffix))
(setq counterStr (PPDF-pad-left (itoa (1+ maxMerged)) 2 "0"))
(setq mergedName
(strcat (PPDF-file-prefix prefix suffix)
"_merged_" counterStr ".pdf"))
(setq mergedResult
(PPDF-do-merge printedFiles outpath mergedName mergeAction))
(if mergedResult
(progn
(setq finalFile mergedResult)
(if (and (vl-file-directory-p tmpDir)
(not (equal (strcase (PPDF-trim-slash tmpDir))
(strcase (PPDF-trim-slash outpath)))))
(PPDF-delete-dir-rec tmpDir)))
(princ (strcat "\n[PPDF] " (PPDF-T "msg_no_merge"))))))
(cond
(finalFile
(if (= openAfter "1")
(PPDF-open-file finalFile)
(if (eq (PPDF-show-done (length printedFiles)
(vl-filename-base finalFile)
finalFile
T)
'PPDF-REPEAT)
(setq again T)))
(if (= openFolder "1")
(progn
(PPDF-delay-ms 1000)
(PPDF-open-folder-of finalFile))))
(printedFiles
(if (eq (PPDF-show-done (length printedFiles)
nil
outpath
nil)
'PPDF-REPEAT)
(setq again T))
(if (= openFolder "1")
(progn
(PPDF-delay-ms 1000)
(PPDF-open-folder outpath))))
(T
(alert (PPDF-T "msg_no_frames"))
(setq again T)))
)
'()))
(if (vl-catch-all-error-p caught)
(progn
(if *PPDF-SAVED-UCS* (PPDF-restore-ucs *PPDF-SAVED-UCS*))
(PPDF-plotrot-pop)
(PPDF-restore-layout alayout originalPlotter originalMedia
originalRotation originalStyleSheet originalPlotType originalWithStyles)
(if oldBgPlot  (setvar "BACKGROUNDPLOT" oldBgPlot))
(if oldCmdecho (setvar "CMDECHO" oldCmdecho))
(if (not *PPDF-ABORT-MSG*)
(progn
(setq errText (vl-catch-all-error-message caught))
(if (and errText
(/= errText "")
(not (wcmatch (strcase errText) "*CANCEL*,*QUIT*,*EXIT*")))
(alert (strcat "PPDF: " errText)))))
(setq *PPDF-ABORT-MSG* nil)
(princ (strcat "\n" (PPDF-T "msg_back_to_dialog")))
(setq again T))))))
(setq *error* oldError)
(princ)
)
;;; ============================================================
;;;  Регистрация команды и приглашение при загрузке
;;; ============================================================
(princ "\nPPDF v27-CL loaded. Command: PPDF")
(princ)