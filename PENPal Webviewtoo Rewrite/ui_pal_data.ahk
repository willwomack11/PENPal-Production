; ui_pal_data.ahk
; PALSearch Data Provider - In-memory cache and search functionality
; Handles all PAL item data operations with performance optimizations

#Requires AutoHotkey v2.0

/**
 * PALDataProvider - Manages PAL items with in-memory caching
 * 
 * This class provides fast, cached access to PAL items from the database.
 * It loads all items once on initialization and filters them in memory,
 * eliminating database queries during search for maximum performance.
 */
class PALDataProvider {
    
    db := 0           ; Database reference (passed from UIHost)
    cache := []       ; In-memory cache of all enabled PAL items
    
    /**
     * Initialize the data provider
     * @param db - Database instance from UIHost
     */
    __New(db) {
        startTime := A_TickCount
        this._Log("STARTUP: PALDataProvider.__New() started")
        
        this.db := db
        this.cache := []
        
        t := A_TickCount
        this._LoadCache()
        this._Log("STARTUP: Cache loaded in " (A_TickCount - t) "ms (" this.cache.Length " items)")
        
        this._Log("STARTUP: PALDataProvider initialized in " (A_TickCount - startTime) "ms")
    }
    
    _Log(msg) {
        try {
            logPath := A_ScriptDir . "\data\penpal.log"
            ; Check file size and rotate if needed (1MB threshold)
            if (FileExist(logPath)) {
                try {
                    logSize := FileGetSize(logPath)
                    if (logSize > 1048576) {  ; 1MB = 1048576 bytes
                        ; Rotate: rename current log to .old
                        oldLogPath := logPath . ".old"
                        try FileDelete(oldLogPath)  ; Delete previous .old if exists
                        try FileMove(logPath, oldLogPath, 1)  ; Move current to .old
                        ; New log will be created on FileAppend below
                    }
                } catch {
                    ; If rotation fails, just continue writing (better than losing logs)
                }
            }
            FileAppend(Format("{}\t{}\t{}\n", A_Now, A_TickCount, msg), logPath, "UTF-8")
        } catch {
        }
    }
    
    /**
     * Load all enabled PAL items from database into memory cache
     * This runs once on initialization and when cache is invalidated
     */
    _LoadCache() {
        try {
            this._Log("STARTUP: _LoadCache() started")
            OutputDebug("PALData: Loading cache from database...")
            
            ; Get all enabled items, ordered by frecency (use_count) and name
            t := A_TickCount
            result := this.db.DB_ListPALItems()
            this._Log("STARTUP: DB_ListPALItems() took " (A_TickCount - t) "ms")
            
            ; Unwrap the result (DB_ListPALItems returns _OkObj for RPC compatibility)
            if (IsObject(result) && result.Has("ok") && result["ok"] && result.Has("data")) {
                this.cache := result["data"]
            } else {
                this.cache := []
            }
            
            OutputDebug("PALData: Loaded " this.cache.Length " items into cache")
            
            ; Debug: Log item types
            typeCount := Map()
            for _, item in this.cache {
                itemType := item["type"]
                typeCount[itemType] := (typeCount.Has(itemType) ? typeCount[itemType] : 0) + 1
            }
            
            for type, count in typeCount {
                OutputDebug("PALData: - " type ": " count " items")
                this._Log("STARTUP: Item type " type ": " count " items")
            }
            
            this._Log("STARTUP: _LoadCache() completed")
            
        } catch as e {
            this._Log("STARTUP: _LoadCache() ERROR - " e.Message)
            OutputDebug("PALData: Error loading cache - " e.Message)
            this.cache := []
        }
    }
    
    /**
     * Search cached items by query and optional prefix
     * All filtering happens in memory for maximum speed
     * 
     * @param query - Search term (case-insensitive)
     * @param prefix - Optional type filter (jw, url, form, dept, app, pal)
     * @return Array of matching items, scored and sorted by relevance
     */
    Search(query, prefix := "") {
        try {
            OutputDebug("PALData: Search called - query='" query "' prefix='" prefix "'")
            
            ; If empty query and no prefix, return all items (sorted)
            if (query = "" && prefix = "") {
                OutputDebug("PALData: Empty search - returning all " this.cache.Length " items")
                ; Apply sorting even without query for consistent ordering
                return this._SortByTypeAndName(this.cache)
            }
            
            ; Filter items
            filtered := this._FilterItems(query, prefix)
            OutputDebug("PALData: Filtered to " filtered.Length " items")
            
            ; Score and sort if we have a query term
            if (query != "") {
                filtered := this._ScoreAndSort(filtered, query)
                OutputDebug("PALData: Scored and sorted results")
            } else {
                ; Just filter, no query - sort by type and name
                filtered := this._SortByTypeAndName(filtered)
            }
            
            return filtered
            
        } catch as e {
            OutputDebug("PALData: Search error - " e.Message)
            return []
        }
    }
    
    /**
     * Filter items by type (prefix) and name (query)
     * 
     * @param query - Search term for name matching
     * @param prefix - Type filter (empty = all types)
     * @return Array of filtered items
     */
    _FilterItems(query, prefix) {
        filtered := []
        queryLower := StrLower(query)
        
        for _, item in this.cache {
            ; Filter by type if prefix specified
            if (prefix != "" && StrLower(item["type"]) != prefix) {
                continue
            }
            
            ; Filter by name if query specified
            if (query != "") {
                nameLower := StrLower(item["name"])
                if (!InStr(nameLower, queryLower)) {
                    continue
                }
            }
            
            ; Item matches both filters
            filtered.Push(item)
        }
        
        return filtered
    }
    
    /**
     * Score items by relevance and sort by score
     * Scoring: Exact match (3) > Starts with (2) > Contains (1)
     * 
     * @param items - Array of items to score
     * @param query - Search query for scoring
     * @return Sorted array (highest score first)
     */
    _ScoreAndSort(items, query) {
        queryLower := StrLower(query)
        
        ; Score each item
        for _, item in items {
            nameLower := StrLower(item["name"])
            
            ; Exact match = highest priority
            if (nameLower = queryLower) {
                item["_score"] := 3
            }
            ; Starts with = medium priority
            else if (SubStr(nameLower, 1, StrLen(queryLower)) = queryLower) {
                item["_score"] := 2
            }
            ; Contains = lowest priority
            else {
                item["_score"] := 1
            }
        }
        
        ; Sort by score (descending), then by use_count (descending), then by name (ascending)
        ; Bubble sort for simplicity (good enough for small datasets)
        Loop items.Length - 1 {
            outerIndex := A_Index
            Loop items.Length - outerIndex {
                innerIndex := A_Index
                currentIdx := innerIndex
                nextIdx := innerIndex + 1
                
                current := items[currentIdx]
                next := items[nextIdx]
                
                ; Compare: score DESC, type ASC, use_count DESC, name ASC
                shouldSwap := false
                
                if (current["_score"] < next["_score"]) {
                    shouldSwap := true
                }
                else if (current["_score"] = next["_score"]) {
                    ; Compare type (ascending)
                    currentType := current.Has("type") ? current["type"] : ""
                    nextType := next.Has("type") ? next["type"] : ""
                    typeCompare := StrCompare(currentType, nextType)
                    
                    if (typeCompare > 0) {
                        shouldSwap := true
                    }
                    else if (typeCompare = 0) {
                        ; Same type, compare use_count
                        currentUseCount := current.Has("use_count") ? current["use_count"] : 0
                        nextUseCount := next.Has("use_count") ? next["use_count"] : 0
                        
                        if (currentUseCount < nextUseCount) {
                            shouldSwap := true
                        }
                        else if (currentUseCount = nextUseCount) {
                            ; Same use_count, compare name
                            if (StrCompare(current["name"], next["name"]) > 0) {
                                shouldSwap := true
                            }
                        }
                    }
                }
                
                if (shouldSwap) {
                    items[currentIdx] := next
                    items[nextIdx] := current
                }
            }
        }
        
        return items
    }
    
    /**
     * Sort items by type (ascending) then name (ascending)
     * Used when no query is provided for consistent ordering
     * 
     * @param items - Array of items to sort
     * @return Sorted array
     */
    _SortByTypeAndName(items) {
        if (!items || items.Length = 0)
            return items
        
        ; Bubble sort by type, then name
        Loop items.Length - 1 {
            outerIndex := A_Index
            Loop items.Length - outerIndex {
                innerIndex := A_Index
                currentIdx := innerIndex
                nextIdx := innerIndex + 1
                
                current := items[currentIdx]
                next := items[nextIdx]
                
                shouldSwap := false
                
                ; Compare type (ascending)
                currentType := current.Has("type") ? current["type"] : ""
                nextType := next.Has("type") ? next["type"] : ""
                typeCompare := StrCompare(currentType, nextType)
                
                if (typeCompare > 0) {
                    shouldSwap := true
                }
                else if (typeCompare = 0) {
                    ; Same type, compare name (ascending)
                    if (StrCompare(current["name"], next["name"]) > 0) {
                        shouldSwap := true
                    }
                }
                
                if (shouldSwap) {
                    items[currentIdx] := next
                    items[nextIdx] := current
                }
            }
        }
        
        return items
    }
    
    /**
     * Update usage statistics for an item
     * Increments use_count and updates last_used timestamp
     * 
     * @param id - Item ID to update
     */
    UpdateUsage(id) {
        try {
            this.db.DB_UpdatePALUsage(id)
            
            ; Update cache to reflect new use_count
            ; This ensures frecency ordering stays accurate
            this.InvalidateCache()
            
            OutputDebug("PALData: Updated usage for id=" id)
        } catch as e {
            OutputDebug("PALData: UpdateUsage error - " e.Message)
        }
    }
    
    /**
     * Invalidate and reload cache
     * Call this when items are added, edited, or deleted
     */
    InvalidateCache() {
        OutputDebug("PALData: Cache invalidated - reloading...")
        this._LoadCache()
    }
    
    /**
     * Parse metadata string into Map
     * Format: "key=value|key2=value2"
     * 
     * @param metaStr - Metadata string from database
     * @return Map of key-value pairs
     */
    _ParseMetadata(metaStr) {
        result := Map()
        
        if (!metaStr || metaStr = "") {
            return result
        }
        
        pairs := StrSplit(metaStr, "|")
        for _, pair in pairs {
            if (InStr(pair, "=")) {
                parts := StrSplit(pair, "=", , 2)
                key := Trim(parts[1])
                value := parts.Length > 1 ? parts[2] : ""
                result[key] := value
            }
        }
        
        return result
    }
}

