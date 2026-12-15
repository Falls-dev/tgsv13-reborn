// NanoWord from SierraBay12, using the local file and printer APIs.
#define NANOWORD_MAX_LENGTH 4096

/datum/computer_file/program/wordprocessor
	filename = "wordprocessor"
	filedesc = "NanoWord"
	extended_desc = "Edits, previews and prints text documents."
	program_icon = "file-alt"
	downloader_category = PROGRAM_CATEGORY_SERVICE
	size = 4
	tgui_id = "NtosWordProcessor"
	var/browsing = FALSE
	var/document_name
	var/datum/weakref/document_ref
	var/draft = ""
	var/dirty = FALSE
	var/error_message

/datum/computer_file/program/wordprocessor/ui_data(mob/user)
	return list(
		"error" = error_message,
		"has_hdd" = computer.system_drive.check_functionality(),
		"has_printer" = TRUE,
		"browsing" = browsing,
		"open_file" = document_name,
		"filename" = document_name || "Untitled",
		"is_edited" = dirty,
		"max_length" = NANOWORD_MAX_LENGTH,
		"raw_data" = draft,
		"filedata" = render_draft(),
		"files" = browsing ? list_documents(computer.stored_files) : null,
		"usbconnected" = !!computer.inserted_disk,
		"usbfiles" = browsing && computer.inserted_disk ? list_documents(computer.inserted_disk.stored_files) : null,
	)

/datum/computer_file/program/wordprocessor/proc/list_documents(list/datum/computer_file/files)
	var/list/documents = list()
	for(var/datum/computer_file/data/text/file in files)
		if(file.filetype == "TXT")
			documents += list(list("name" = file.filename, "size" = file.size, "read_only" = file.undeletable))
	return documents

/// Accept only the formatting tags exposed by the editor and encode all other input.
/datum/computer_file/program/wordprocessor/proc/render_draft()
	var/rendered = replacetext(html_encode(draft), "\n", "<br>")
	for(var/tag in list("b", "i", "u", "h1", "h2", "center"))
		rendered = replacetext(rendered, "\[[tag]\]", "<[tag]>")
		rendered = replacetext(rendered, "\[/[tag]\]", "</[tag]>")
	rendered = replacetext(rendered, "\[hr\]", "<hr>")
	rendered = replacetext(rendered, "\[list\]", "<ul>")
	rendered = replacetext(rendered, "\[/list\]", "</ul>")
	return replacetext(rendered, "\[*\]", "<li>")

/datum/computer_file/program/wordprocessor/proc/update_draft(content)
	if(!istext(content))
		return FALSE
	var/bounded = copytext_char(content, 1, NANOWORD_MAX_LENGTH + 1)
	if(draft != bounded)
		dirty = TRUE
		draft = bounded
	return TRUE

/datum/computer_file/program/wordprocessor/proc/save_document(name, datum/computer_file/data/text/existing)
	if(!computer.system_drive.check_functionality())
		return FALSE
	if(existing && (existing.undeletable || !(existing in computer.stored_files)))
		return FALSE
	var/datum/computer_file/data/text/saved = existing || new /datum/computer_file/data/text
	var/old_text = saved.stored_text
	var/old_size = saved.size
	saved.filename = name
	saved.stored_text = draft
	saved.calculate_size()
	if(existing)
		var/difference = saved.size - old_size
		if(computer.system_drive.used_space + difference > computer.system_drive.capacity)
			saved.stored_text = old_text
			saved.size = old_size
			return FALSE
		computer.system_drive.used_space += difference
	else if(!computer.store_file(saved))
		qdel(saved)
		return FALSE
	document_ref = WEAKREF(saved)
	document_name = saved.filename
	dirty = FALSE
	return TRUE

/datum/computer_file/program/wordprocessor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	switch(action)
		if("PRG_loadmenu", "PRG_closebrowser")
			update_draft(params["content"])
			browsing = action == "PRG_loadmenu"
			return TRUE
		if("PRG_backtomenu")
			error_message = null
			return TRUE
		if("PRG_updatecontent")
			return update_draft(params["content"])
		if("PRG_openfile", "PRG_newfile")
			update_draft(params["content"])
			if(dirty && tgui_alert(user, "Discard unsaved changes?", "NanoWord", list("Discard", "Cancel")) != "Discard")
				return TRUE
			if(QDELETED(src) || computer?.active_program != src || ui.status < UI_INTERACTIVE)
				return TRUE
			if(action == "PRG_newfile")
				document_name = null
				document_ref = null
				draft = ""
			else
				var/obj/item/disk/computer/disk = params["usb"] ? computer.inserted_disk : null
				if(params["usb"] && !disk)
					return TRUE
				var/datum/computer_file/data/text/file = computer.find_file_by_name(params["name"], disk)
				if(!istype(file) || file.filetype != "TXT")
					error_message = "The selected document is unavailable."
					return TRUE
				document_name = file.filename
				document_ref = disk ? null : WEAKREF(file)
				draft = file.stored_text
			dirty = FALSE
			browsing = FALSE
			return TRUE
		if("PRG_savefile", "PRG_saveasfile")
			update_draft(params["content"])
			var/datum/computer_file/data/text/file = action == "PRG_savefile" ? document_ref?.resolve() : null
			if(file && (file.undeletable || !(file in computer.stored_files)))
				file = null
			var/name = file?.filename
			if(!name)
				name = trim(tgui_input_text(user, "Document name", "NanoWord", document_name, max_length = 48))
			if(QDELETED(src) || computer?.active_program != src || ui.status < UI_INTERACTIVE || !length(name))
				return TRUE
			if(!save_document(name, file))
				error_message = "Unable to save. Check the file name and drive space."
			return TRUE
		if("PRG_printfile")
			update_draft(params["content"])
			if(!computer.print_text(render_draft(), document_name || "NanoWord document"))
				error_message = "The printer is out of paper."
			return TRUE
	return FALSE

#undef NANOWORD_MAX_LENGTH
