/************************************************************************
 * @description SQLite class
 * @file CSQLite.ahk
 * @author thqby
 * @date 2022/04/23
 * @version 0.0.4
 ***********************************************************************/

class CSQLite {
	static Version := "", _SQLiteDLL := A_ScriptDir . "\SQLite3.dll", _RefCount := 0, hModule := 0
	static _MinVersion := "3.29"

	__New(DllFolder := "") {
		this._Path := ""						; Database path											(String)
		this.ptr := 0					  ; Database handle										 (Pointer)
		if (CSQLite._RefCount = 0) {
			SQLiteDLL := CSQLite._SQLiteDLL
			if FileExist(DllFolder "\SQLite3.dll")
				SQLiteDLL := CSQLite._SQLiteDLL := DllFolder "\SQLite3.dll"
			if (!DllCall("GetModuleHandle", "Str", SQLiteDLL, "UPtr")
				&& !(CSQLite.hModule := DllCall("LoadLibrary", "Str", SQLiteDLL, "UPtr")))
				throw Error("DLL " SQLiteDLL " does not exist!")
			CSQLite.Version := StrGet(DllCall("SQLite3.dll\sqlite3_libversion", "Cdecl UPtr"), "UTF-8")
			SQLVersion := StrSplit(CSQLite.Version, ".")
			MinVersion := StrSplit(CSQLite._MinVersion, ".")
			if (SQLVersion[1] < MinVersion[1]) || ((SQLVersion[1] = MinVersion[1]) && (SQLVersion[2] < MinVersion[2])) {
				DllCall("FreeLibrary", "Ptr", CSQLite.hModule), CSQLite.hModule := 0
				throw Error("Version " . CSQLite.Version . " of SQLite3.dll is not supported!`n`n"
					. "You can download the current version from www.sqlite.org!")
			}
		}
		CSQLite._RefCount += 1
	}
	; ===================================================================================================================
	; DESTRUCTOR __Delete
	; ===================================================================================================================
	__Delete() {
		if (this.ptr)
			this.CloseDB()
		CSQLite._RefCount -= 1
		if (CSQLite._RefCount = 0) {
			if (CSQLite.hModule)
				DllCall("FreeLibrary", "Ptr", CSQLite.hModule)
		}
	}
	_StrToUTF8(Str) => (StrPut(Str, buf := Buffer(StrPut(Str, "utf-8")), "utf-8"), buf)
	_ErrMsg() => ((RC := DllCall("SQLite3.dll\sqlite3_errmsg", "ptr", this, "Cdecl Ptr")) ? StrGet(RC, "UTF-8") : "")
	_ErrCode() => DllCall("SQLite3.dll\sqlite3_errcode", "ptr", this, "Cdecl Int")
	_ReturnMsg(RC) {
		static Msg := Map(1, "SQL????????"
			, 2, "SQLite??????"
			, 3, "????"
			, 4, "??????????"
			, 5, "????????"
			, 6, "???????????"
			, 7, "??malloc()??????"
			, 8, "???????????"
			, 9, "???sqlite3_interupt()????"
			, 10, "??????I/O??"
			, 11, "??????????"
			, 12, "sqlite3_file_control()????????"
			, 13, "????????????"
			, 14, "?????????"
			, 15, "?????????"
			, 16, "?????"
			, 17, "????????"
			, 18, "???????????????"
			, 19, "?????????"
			, 20, "???????"
			, 21, "???????"
			, 22, "?????????????"
			, 23, "????"
			, 24, "?????????"
			, 25, "???sqlite3_bind()??????????"
			, 26, "???????????????"
			, 100, "sqlite3_step()?????????"
			, 101, "sqlite3_step()??????")
		return Msg.Get(RC, "")
	}
	; ===================================================================================================================
	; Properties
	; ===================================================================================================================
	ErrorMsg := ""              ; Error message                           (String)
	ErrorCode := 0              ; SQLite error code / ErrorLevel          (Variant)
	OpenDB(DBPath, Access := "W", Create := true) {
		static SQLITE_OPEN_READONLY := 0x01 ; Database opened as read-only
		static SQLITE_OPEN_READWRITE := 0x02 ; Database opened as read-write
		static SQLITE_OPEN_CREATE := 0x04 ; Database will be created if not exists
		static MEMDB := ":memory:"
		this.ErrorMsg := "", this.ErrorCode := 0
		if (DBPath = "")
			DBPath := MEMDB
		if (DBPath = this._Path) && (this.ptr)
			return true
		if (this.ptr)
			return (this.ErrorMsg := "You must first close DB " . this._Path . "!", false)
		Flags := 0, Access := SubStr(Access, 1, 1)
		if (Access != "W") && (Access != "R")
			Access := "R"
		Flags := SQLITE_OPEN_READONLY
		if (Access = "W") {
			Flags := SQLITE_OPEN_READWRITE
			if (Create)
				Flags |= SQLITE_OPEN_CREATE
		}
		this._Path := DBPath
		if (RC := DllCall("SQLite3.dll\sqlite3_open_v2", "Ptr", this._StrToUTF8(DBPath), "Ptr*", &HDB := 0, "Int", Flags, "Ptr", 0, "Cdecl Int"))
			return (this._Path := "", this.ErrorMsg := this._ErrMsg(), this.ErrorCode := RC, false)
		this.ptr := HDB
		static pfns := Map()
		for fn in [regexp, regex_replace]
			this.createScalarFunction(fn.Name, pfns.Get(fn, 0) || pfns[fn] := CallbackCreate(fn, "F C"), fn.MaxParams)
		return true
		regexp(Context, ArgC, vals) {
			regexNeedle := DllCall("SQLite3.dll\sqlite3_value_text16", "Ptr", NumGet(vals + 0, "Ptr"), "Cdecl Str")
			search := DllCall("SQLite3.dll\sqlite3_value_text16", "Ptr", NumGet(vals + A_PtrSize, "Ptr"), "Cdecl Str")
			DllCall("SQLite3.dll\sqlite3_result_int", "Ptr", Context, "Int", RegexMatch(search, regexNeedle), "Cdecl") ; 0 = false, 1 = true
		}
		regex_replace(Context, ArgC, vals) {
			search := DllCall("SQLite3.dll\sqlite3_value_text16", "Ptr", NumGet(vals + 0, "Ptr"), "Cdecl Str")
			regexNeedle := DllCall("SQLite3.dll\sqlite3_value_text16", "Ptr", NumGet(vals + A_PtrSize, "Ptr"), "Cdecl Str")
			Replacement := DllCall("SQLite3.dll\sqlite3_value_text16", "Ptr", NumGet(vals + A_PtrSize * 2, "Ptr"), "Cdecl Str")
			DllCall("SQLite3.dll\sqlite3_result_text16", "Ptr", Context, "Str", RegExReplace(search, regexNeedle, Replacement), "Int", -1, "Ptr", 0, "Cdecl")
		}
	}
	; ===================================================================================================================
	; METHOD CloseDB        Close database
	; Parameters:           None
	; return values:        On success  - true
	;                       On failure  - false, ErrorMsg / ErrorCode contain additional information
	; ===================================================================================================================
	CloseDB() {
		this.ErrorMsg := "", this.ErrorCode := 0, this.SQL := ""
		if !this.ptr
			return true
		if (RC := DllCall("SQLite3.dll\sqlite3_close", "ptr", this, "Cdecl Int"))
			return (this.ErrorMsg := this._ErrMsg(), this.ErrorCode := RC, false)
		this._Path := "", this.ptr := 0
		return true
	}
	; ===================================================================================================================
	LoadOrSaveDb(DBPath, isSave := 0) {
		static SQLITE_OPEN_READONLY := 0x01 ; Database opened as read-only
		static SQLITE_OPEN_READWRITE := 0x02 ; Database opened as read-write
		static SQLITE_OPEN_CREATE := 0x04 ; Database will be created if not exists
		this.ErrorMsg := "", this.ErrorCode := 0, HDB := 0
		if (DBPath = "")
			return false
		if (!this.ptr)
			return (this.ErrorMsg := "You must first Open Memory DB!", false)
		Flags := SQLITE_OPEN_READWRITE, Flags |= SQLITE_OPEN_CREATE

		if (RC := DllCall("SQLite3.dll\sqlite3_open_v2", "Ptr", this._StrToUTF8(isSave ? (tmp := StrReplace(DBPath, ".db", ".tmp")) : DBPath),
			"Ptr*", &HDB, "Int", Flags, "Ptr", 0, "Cdecl Int"))
			return (this.ErrorMsg := this._ErrMsg(), this.ErrorCode := RC, false)
		pFrom := (isSave ? this.ptr : HDB), pTo := (isSave ? HDB : this.ptr)
		pBackup := DllCall("SQLite3.dll\sqlite3_backup_init", "Ptr", pTo, "AStr", "main", "Ptr", pFrom, "AStr", "main", "Cdecl Int")
		if (pBackup) {
			DllCall("SQLite3.dll\sqlite3_backup_step", "Ptr", pBackup, "Int", -1, "Cdecl Int")
			DllCall("SQLite3.dll\sqlite3_backup_finish", "Ptr", pBackup, "Cdecl Int")
		}
		RC := DllCall("SQLite3.dll\sqlite3_errcode", "Ptr", pTo, "Cdecl Int")
		DllCall("SQLite3.dll\sqlite3_close", "Ptr", HDB, "Cdecl Int")
		if (RC) {
			this._Path := "", this.ErrorMsg := this._ErrMsg(), this.ErrorCode := RC
			if (isSave)
				FileDelete tmp
			return false
		}
		if (isSave) {
			if (FileGetSize(tmp, "K") < 16)
				return (FileDelete(tmp), false)
			FileMove tmp, DBPath, 1
			this.Changes := 0
		}
		return true
	}
	; ===================================================================================================================
	; METHOD AttachDB       Add another database file to the current database connection
	;                       http://www.sqlite.org/lang_attach.html
	; Parameters:           DBPath      - Path of the database file
	;                       DBAlias     - Database alias name used internally by SQLite
	; return values:        On success  - true
	;                       On failure  - false, ErrorMsg / ErrorCode contain additional information
	; ===================================================================================================================
	AttachDB(DBPath, DBAlias) => this.Exec("ATTACH DATABASE '" . DBPath . "' As " . DBAlias . ";")

	; ===================================================================================================================
	; METHOD DetachDB       Detaches an additional database connection previously attached using AttachDB()
	;                       http://www.sqlite.org/lang_detach.html
	; Parameters:           DBAlias     - Database alias name used with AttachDB()
	; return values:        On success  - true
	;                       On failure  - false, ErrorMsg / ErrorCode contain additional information
	; ===================================================================================================================
	DetachDB(DBAlias) => this.Exec("DETACH DATABASE " . DBAlias . ";")
	Exec(SQL, pCallback := 0) {
		this.ErrorMsg := "", this.ErrorCode := 0
		if !(this.ptr)
			return (this.ErrorMsg := "Invalid database handle!", false)
		RC := DllCall("SQLite3.dll\sqlite3_exec", "ptr", this, "Ptr", this._StrToUTF8(SQL), "Ptr", pCallback, "Ptr", ObjPtr(this), "Ptr*", &Err := 0, "Cdecl Int")
		if (RC) {
			this.ErrorMsg := this._ReturnMsg(RC) || StrGet(Err, "UTF-8")
			this.ErrorCode := RC
			DllCall("SQLite3.dll\sqlite3_free", "Ptr", Err, "Cdecl")
			return false
		}
		return true
	}
	GetTable(SQL, &TB, pcall := 0) {
		static callback_gettable_ptr := CallbackCreate(callback_gettable, "F C")
		this.ErrorMsg := "", this.ErrorCode := 0
		if !(this.ptr)
			return (this.ErrorMsg := "Invalid database handle!", false)
		TB := { RowCount: 0, Rows: [] }
		RC := DllCall("SQLite3.dll\sqlite3_exec", "ptr", this, "Ptr", SQL := this._StrToUTF8(SQL)
			, "Ptr", (pcall != -1 && pcall || callback_gettable_ptr), "Ptr", ObjPtr(TB), "Ptr*", &Err := 0, "Cdecl Int")
		if (RC) {
			this.ErrorMsg := this._ReturnMsg(RC) || StrGet(Err, "UTF-8")
			this.ErrorCode := RC, DllCall("SQLite3.dll\sqlite3_free", "Ptr", Err, "Cdecl")
			return false
		} else if (pcall = -1) {
			RC := DllCall("SQlite3.dll\sqlite3_prepare_v2", "ptr", this, "Ptr", SQL, "Int", -1, "Ptr*", &Stmt := 0, "Ptr", 0, "Cdecl Int")
			TB.Cols := [], TB.ColCount := DllCall("SQlite3.dll\sqlite3_column_count", "Ptr", Stmt, "Cdecl Int")
			Loop TB.ColCount
				TB.Cols.Push(StrGet(DllCall("SQlite3.dll\sqlite3_column_name16", "Ptr", Stmt, "Int", A_Index - 1, "Cdecl UPtr"), "UTF-16"))
			DllCall("SQLite3.dll\sqlite3_finalize", "Ptr", Stmt, "Cdecl Int")
		}
		return true
		callback_gettable(TB, coln, vals, cols) {
			arr := Array(), TBobj := ObjFromPtrAddRef(TB)
			Loop coln
				arr.Push(StrGet(NumGet(vals + A_PtrSize * (A_Index - 1), "Ptr"), "UTF-8"))
			TBobj.Rows.Push(arr), TBobj.RowCount++
			return 0
		}
	}
	createScalarFunction(name, pfn, params) {
		this.ErrorMsg := "", this.ErrorCode := 0
		if (err := DllCall("SQLite3.dll\sqlite3_create_function16", "ptr", this, "Str", name, "Int", params, "Int", 0x801, "Ptr", 0, "Ptr", pfn, "Ptr", 0, "Ptr", 0, "Cdecl Int"))
			return (this.ErrorMsg := this._ErrMsg(), this.ErrorCode := err, false)
		return true
	}
	Changes() => DllCall("SQLite3.dll\sqlite3_changes", "ptr", this, "Cdecl Int")
	LastInsertRowID() => DllCall("SQLite3.dll\sqlite3_last_insert_rowid", "ptr", this, "Cdecl Int64")
	TotalChanges() => DllCall("SQLite3.dll\sqlite3_total_changes", "ptr", this, "Cdecl Int")
	SetTimeout(Timeout := 1000) {
		this.ErrorMsg := "", this.ErrorCode := 0, this.SQL := ""
		if !(this.ptr)
			return (this.ErrorMsg := "Invalid database handle!", false)
		RC := DllCall("SQLite3.dll\sqlite3_busy_timeout", "ptr", this, "Int", Timeout, "Cdecl Int")
		if (RC)
			return (this.ErrorMsg := this._ErrMsg(), this.ErrorCode := RC, false)
		return true
	}
}


