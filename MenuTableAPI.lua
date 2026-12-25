
BuildEnv(...)

local makedCategorys = {}
local validCategorys = {}
local currentCodeCache

local historyMenuTables
local activityCodeCaches

do
    local function f()
        return { --
            [ACTIVITY_FILTER_BROWSE] = {},
            [ACTIVITY_FILTER_CREATE] = {},
            [ACTIVITY_FILTER_OTHER] = {},
        }
    end

    historyMenuTables = f()
    activityCodeCaches = f()
end

local function initValidCategorys()
    wipe(validCategorys)
    for i, baseFilter in ipairs({Enum.LFGListFilter.PvE, Enum.LFGListFilter.PvP}) do
        for _, categoryId in ipairs(C_LFGList.GetAvailableCategories(baseFilter)) do
            validCategorys[categoryId] = C_LFGList.GetLfgCategoryInfo(categoryId)
        end
    end
end

local function isCategoryValid(categoryId)
    return validCategorys[categoryId]
end

local function MakeActivityMenuTable(activityId, baseFilter, customId, menuType)
	--2022-11-17
    --local fullName, shortName, categoryId, groupId, _, filters = C_LFGList.GetActivityInfo(activityId)

	local activityInfo = C_LFGList.GetActivityInfoTable(activityId);
	local fullName = activityInfo.fullName;
	local shortName = activityInfo.shortName;
	local categoryId = activityInfo.categoryID;
	local groupId = activityInfo.groupFinderActivityGroupID;
	local filters = activityInfo.filters;

    if customId then
        fullName = ACTIVITY_CUSTOM_NAMES[customId]
    end

    local data = {}

    -- 2 普通, 凋魂之殇（普通）  --print(categoryId, groupId, shortName, "," , fullName)
    -- 3 英雄,  尼奥罗萨，觉醒之城（英雄）
    -- 113 难度1, 扭曲回廊
    -- 4 2v2 竞技场（2v2）
    data.text = fullName
    if categoryId == 113 then
        data.text = fullName .. " " .. shortName
    end
    data.fullName = fullName
    data.categoryId = categoryId
    data.groupId = groupId
    data.activityId = activityId
    data.customId = customId
    data.filters = filters
    data.baseFilter = baseFilter
    data.value = GetActivityCode(activityId, customId, categoryId, groupId)
    if menuType == ACTIVITY_FILTER_BROWSE then
        local categoryInfo = validCategorys[categoryId]
        data.full = categoryInfo and categoryInfo.name or fullName
    end

    currentCodeCache[data.value] = data
    return data
end

local function MakeCustomActivityMenuTable(activityId, baseFilter, customId, menuType)
    local data = MakeActivityMenuTable(activityId, baseFilter, customId, menuType)

    local customData = ACTIVITY_CUSTOM_DATA.A[activityId]
    if customData and not customId then
        data.menuTable = {}
        data.hasArrow = true

        for _, id in ipairs(customData) do
            tinsert(data.menuTable, MakeActivityMenuTable(activityId, baseFilter, id, menuType))
        end
    end
    return data
end

local function isClickable(menuType)
    if menuType == ACTIVITY_FILTER_BROWSE then
        return true
    elseif menuType == ACTIVITY_FILTER_OTHER then
        return true
    end
end

local function MakeGroupMenuTable(categoryId, groupId, baseFilter, menuType, activityIds)
    local data = {}
    data.text = C_LFGList.GetActivityGroupInfo(groupId)
    data.categoryId = categoryId
    data.groupId = groupId
    data.baseFilter = baseFilter
    -- data.notClickable = categoryId == 1 or not isClickable(menuType)
    data.notClickable = true
    data.value = not data.notClickable and GetActivityCode(nil, nil, categoryId, groupId)
    data.tooltipTitle = L['请选择具体副本难度']
    data.tooltipOnButton = true

    if data.value then
        currentCodeCache[data.value] = data
    end

    local menuTable = {}
    local shownActivities = {}

    for _, activityId in ipairs(activityIds or C_LFGList.GetAvailableActivities(categoryId, groupId)) do
        tinsert(menuTable, MakeCustomActivityMenuTable(activityId, baseFilter, nil, menuType))
        shownActivities[activityId] = true
    end

    local customData = ACTIVITY_CUSTOM_DATA.G[groupId]
    if customData then
        for _, id in ipairs(customData) do
            local activityId = ACTIVITY_CUSTOM_IDS[id]
            if activityId and shownActivities[activityId] then
                tinsert(menuTable, MakeActivityMenuTable(activityId, baseFilter, id, menuType))
            end
        end
    end

    if #menuTable > 0 then
        data.text = data.text or menuTable[1].text
        data.fullName = data.text
        data.menuTable = menuTable
        data.hasArrow = true
    end
    return data
end

-- 12.1 至暗之夜第 2 赛季：挑战地图 ID -> 集合石活动 ID。仅在可用活动缺失时补齐。
local seasonFallback = {
    {588, 1933}, {586, 1952}, {587, 1950}, {584, 1949},
    {585, 1951}, {249, 514}, {399, 1176}, {250, 504},
}

local function GetDungeonCatalog()
    local filter = Enum.LFGListFilter
    local seasonGroups = filter.CurrentSeason and
        C_LFGList.GetAvailableActivityGroups(2, bit.bor(filter.CurrentSeason, filter.PvE)) or {}
    local maps = C_ChallengeMode.GetMapTable() or {}
    local challengeIds, mapIds, mapGroups = {}, {}, {}
    for _, id in ipairs(maps) do
        challengeIds[id] = true
        local mapId = select(6, C_ChallengeMode.GetMapUIInfo(id))
        if mapId then mapIds[mapId] = true end
    end

    local groups, byGroup, seen, keys = {}, {[0] = {}}, {}, {}
    local function add(activityId)
        if seen[activityId] then return end
        local info = C_LFGList.GetActivityInfoTable(activityId)
        if not info or info.categoryID ~= 2 or not info.fullName then return end
        local groupId = info.groupFinderActivityGroupID
        if not groupId then return end
        seen[activityId] = true
        if not byGroup[groupId] then
            tinsert(groups, groupId)
            byGroup[groupId] = {}
        end
        tinsert(byGroup[groupId], activityId)
        if MSUtils.Activity.isMythicPlusActivity(activityId, info) then
            keys[groupId] = activityId
            if mapIds[info.mapID] then mapGroups[groupId] = true end
        end
    end

    -- 分组列表与活动列表可能不同步；保留普通、英雄和史诗等所有可用难度。
    for _, activityId in ipairs(C_LFGList.GetAvailableActivities(2)) do add(activityId) end
    local loaded = {}
    local function loadGroup(groupId)
        if loaded[groupId] then return end
        loaded[groupId] = true
        for _, activityId in ipairs(C_LFGList.GetAvailableActivities(2, groupId)) do
            add(activityId)
        end
    end
    for _, groupId in ipairs(C_LFGList.GetAvailableActivityGroups(2)) do
        loadGroup(groupId)
    end
    for _, groupId in ipairs(seasonGroups) do
        if not keys[groupId] then loadGroup(groupId) end
    end

    local fallback, fallbackGroups = {}, {}
    for _, pair in ipairs(seasonFallback) do
        local challengeId, activityId = pair[1], pair[2]
        local info = C_LFGList.GetActivityInfoTable(activityId)
        local groupId = info and info.groupFinderActivityGroupID
        if groupId then
            fallback[groupId] = activityId
            tinsert(fallbackGroups, groupId)
            if challengeIds[challengeId] then mapGroups[groupId] = true end
        end
    end

    -- 若活动组只加载了一部分，可用挑战地图补齐；两者冲突时以活动组为准。
    local current, season = {}, {}
    local retry = #seasonGroups == 0 or #maps == 0
    local function include(groupId)
        if current[groupId] then return end
        current[groupId] = true
        if not keys[groupId] and fallback[groupId] then
            retry = true
            add(fallback[groupId])
        end
        if keys[groupId] then tinsert(season, keys[groupId]) end
    end
    local useMaps = #maps > #seasonGroups
    for _, groupId in ipairs(seasonGroups) do
        include(groupId)
        if not mapGroups[groupId] then useMaps = false end
    end
    if useMaps then
        for _, groupId in ipairs(groups) do
            if mapGroups[groupId] then include(groupId) end
        end
        for _, groupId in ipairs(fallbackGroups) do
            if mapGroups[groupId] then include(groupId) end
        end
    elseif #seasonGroups == 0 and #maps == 0 and GetBuildInfo():match('^12%.1%.') then
        for _, groupId in ipairs(fallbackGroups) do include(groupId) end
    end
    return {
        groups = groups,
        byGroup = byGroup,
        current = current,
        season = season,
        retry = retry or #season < #seasonGroups or #season < #maps,
    }
end

local function MakeVersionMenuTable(categoryId, versionId, baseFilter, menuType, catalog)
    local data = {}
    data.text = _G['EXPANSION_NAME' .. versionId]
    data.notClickable = true

    local menuTable = {}

    for _, groupId in ipairs(catalog and catalog.groups or C_LFGList.GetAvailableActivityGroups(categoryId)) do
        if CATEGORY[versionId].groups[groupId] or (catalog and versionId == #CATEGORY and catalog.current[groupId]) then
            local ids = catalog and catalog.byGroup[groupId]
            tinsert(menuTable, MakeGroupMenuTable(categoryId, groupId, baseFilter, menuType, ids))
        end
    end

    for _, activityId in ipairs(catalog and catalog.byGroup[0] or C_LFGList.GetAvailableActivities(categoryId)) do
        local activityInfo = C_LFGList.GetActivityInfoTable(activityId)
        if CATEGORY[versionId].activities[activityId] and activityInfo and activityInfo.groupFinderActivityGroupID == 0 then
            tinsert(menuTable, MakeCustomActivityMenuTable(activityId, baseFilter, nil, menuType))
        end
    end

    if #menuTable > 0 then
        data.menuTable = menuTable
        data.hasArrow = true
    else
        return
    end
    return data
end

local function MakeCategoryMenuTable(categoryId, baseFilter, menuType, catalog)
    local name = validCategorys[categoryId].name

    local data = {}
    data.text = name
    data.categoryId = categoryId
    data.baseFilter = baseFilter
    data.notClickable = not isClickable(menuType)
    data.value = not data.notClickable and GetActivityCode(nil, nil, categoryId)

    if data.value then
        currentCodeCache[data.value] = data
    end

    local menuTable = {}
    makedCategorys[categoryId] = true

    if categoryId == 2 or categoryId == 3 or categoryId == 121 then
        -- for i = #MAX_PLAYER_LEVEL_TABLE, 0, -1 do
        for i = #CATEGORY, 0, -1 do
            local versionMenu = MakeVersionMenuTable(categoryId, i, baseFilter, menuType, catalog)
            if versionMenu then
                tinsert(menuTable, versionMenu)
            end
        end
    elseif autoChoose and categoryId ~= 6 then
        return MakeCustomActivityMenuTable(C_LFGList.GetAvailableActivities(categoryId)[1], baseFilter, nil, menuType)
    else
        local list = C_LFGList.GetAvailableActivityGroups(categoryId)
        local count = #list
        if count > 1 then
            local s, e, step = 1, count, 1
            if categoryId == 1 then
                s, e, step = e, s, -1
            end
            for i = s, e, step do
                tinsert(menuTable, MakeGroupMenuTable(categoryId, list[i], baseFilter, menuType))
            end
        end
        for _, activityId in ipairs(C_LFGList.GetAvailableActivities(categoryId)) do
			--2022-11-17
			local activityInfo = C_LFGList.GetActivityInfoTable(activityId);
			local groupId = activityInfo.groupFinderActivityGroupID;
            if groupId == 0 or count == 1 then
                tinsert(menuTable, MakeCustomActivityMenuTable(activityId, baseFilter, nil, menuType))
            end
        end
    end

    if #menuTable > 0 then
        data.menuTable = menuTable
        data.hasArrow = true
    end

    return data
end

local PACKED_CATEGORYS = { --
    ['PvP'] = {4, 7, 8, 9, 10, key = 'packedPvp'},
}

local function FindPacked(categoryId)
    for key, v in pairs(PACKED_CATEGORYS) do
        if Profile:GetSetting(v.key) then
            for _, c in ipairs(v) do
                if c == categoryId then
                    return key
                end
            end
        end
    end
end

local function MakePackedCategoryMenuTable(key, baseFilter, menuType)
    local menuTable = {text = key, hasArrow = true, notClickable = true, menuTable = {}}

    for _, categoryId in ipairs(PACKED_CATEGORYS[key]) do
        if isCategoryValid(categoryId) then
            tinsert(menuTable.menuTable, MakeCategoryMenuTable(categoryId, baseFilter, menuType))
        end
    end

    return menuTable
end

local function MakeMenuTable(list, baseFilter, menuType, catalog)
    list = list or {}

    for _, categoryId in ipairs(C_LFGList.GetAvailableCategories(baseFilter)) do
        if isCategoryValid(categoryId) and not makedCategorys[categoryId] then
            local packed = FindPacked(categoryId)
            if packed then
                tinsert(list, MakePackedCategoryMenuTable(packed, baseFilter, menuType))
            elseif categoryId ~= 6 or baseFilter ~= Enum.LFGListFilter.PvE then
                tinsert(list, MakeCategoryMenuTable(categoryId, baseFilter, menuType, categoryId == 2 and catalog))
            end
        end
    end

    return list
end

function GetActivitesMenuTable(menuType)
    currentCodeCache = wipe(activityCodeCaches[menuType])
    wipe(makedCategorys)
    initValidCategorys()

    local list = {}
    local catalog = menuType ~= ACTIVITY_FILTER_OTHER and GetDungeonCatalog()
    MakeMenuTable(list, Enum.LFGListFilter.PvE, menuType, catalog)
    MakeMenuTable(list, Enum.LFGListFilter.PvP, menuType, catalog)

    local dungeons = {}
    if menuType == ACTIVITY_FILTER_BROWSE or menuType == ACTIVITY_FILTER_CREATE then
        for _, id in ipairs(catalog.season) do
            tinsert(dungeons, MakeActivityMenuTable(id, Enum.LFGListFilter.PvE, nil, menuType))
        end
        tinsert(list, 1, {
            text = menuType == ACTIVITY_FILTER_CREATE and L['|cff00ff00最近创建|r'] or L['|cff00ff00最近搜索|r'],
            notClickable = true,
            hasArrow = true,
            menuTable = RefreshHistoryMenuTable(menuType),
        })
        tinsert(list, 2, {
            text = L['|cffffff00当前版本史诗钥石|r'],
            notClickable = true,
            hasArrow = true,
            menuTable = #dungeons > 0 and dungeons or {{text = L['暂无'], disabled = true}},
        })
    end
    return list, dungeons, currentCodeCache, catalog and (catalog.retry or not makedCategorys[2])
end

function RefreshHistoryMenuTable(menuType)
    local menuTable = wipe(historyMenuTables[menuType])
    local currentCodeCache = activityCodeCaches[menuType]
    local list = Profile:GetHistoryList(menuType == ACTIVITY_FILTER_CREATE)

    for _, value in ipairs(list) do
        local data = currentCodeCache[value]
        if data then
            local item = {
                categoryId = data.categoryId,
                groupId = data.groupId,
                activityId = data.activityId,
                customId = data.customId,
                filters = data.filters,
                baseFilter = data.baseFilter,
                value = data.value,
                text = data.text,
                fullName = data.fullName,
                full = data.full,
            }

            tinsert(menuTable, item)
        end
    end

    if #menuTable == 0 then
        tinsert(menuTable, {text = L['暂无'], disabled = true})
    end

    return menuTable
end
