BuildEnv(...)

DealBrowsePanel = Addon:NewModule(CreateFrame('Frame'), 'DealBrowsePanel', 'AceEvent-3.0', 'AceTimer-3.0', 'AceSerializer-3.0',
  'AceBucket-3.0')


function DealBrowsePanel:OnInitialize()
  local gameLocale = GetLocale()
  local lang
  if gameLocale == "zhTW" then
    lang = 'zhCN'
  else
    lang = 'zhTW'
  end

  local enabled = C_LFGList.GetLanguageSearchFilter();
  enabled[lang] = true
  C_LFGList.SaveLanguageSearchFilter(enabled)

  MainPanel:RegisterPanel(L['老手带队'], self, {
      after = L['查找活动'],
      padding = 5,
      topHeight = 100
  })

  self.filters = {}

  local ActivityList = GUI:GetClass('DataGridView'):New(self)
  do
    ActivityList:SetAllPoints(self)
    ActivityList:SetItemHighlightWithoutChecked(true)
    ActivityList:SetItemHeight(32)
    ActivityList:SetItemSpacing(1)
    ActivityList:SetItemClass(Addon:GetClass('BrowseItem'))
    ActivityList:SetSelectMode('RADIO')
    ActivityList:SetScrollStep(9)
    ActivityList:SetItemList(LfgService:GetActivityDealList())
    ActivityList:SetSortHandler(function(activity)
      return activity:BaseSortHandler()
    end)
    ActivityList:RegisterFilter(function(activity, ...)
      local leader = activity:GetLeader()
      if leader == nil then
        return false
      end

      local activitytypeText1
      local activitytypeText2
      local activitytypeText3
      local activitytypeText4
      local activitytypeText5
      local activitytypeText6
      local data = C_LFGList.GetSearchResultMemberCounts(activity:GetID())
      if data then
        local activitytype = DealBrowsePanel.ActivityDropdown:GetText()
        if gameLocale == "zhCN" then
          activitytypeText1 = '地下城'
          activitytypeText2 = '团队副本'
          activitytypeText3 = '评级战场'
          activitytypeText4 = '竞技场'
          activitytypeText5 = '竞技场（2v2）'
          activitytypeText6 = '竞技场（3v3）'
        elseif gameLocale == "enUS" then
          activitytypeText1 = 'Dungeons'
          activitytypeText2 = 'Raids'
          activitytypeText3 = 'Rated Battlegrounds'
          activitytypeText4 = 'Arenas'
          activitytypeText5 = 'Arena (2v2)'
          activitytypeText6 = 'Arena (3v3)'
        else
          activitytypeText1 = '地城'
          activitytypeText2 = '團隊副本'
          activitytypeText3 = '積分戰場'
          activitytypeText4 = '競技場'
          activitytypeText5 = '競技場(2v2)'
          activitytypeText6 = '競技場(3v3)'
        end
        if activitytype == activitytypeText1 then
          if not CheckJobsFilter(data, 1, 1, 3, true, activity) then
            return false
          end
        elseif activitytype == activitytypeText2 then
          if not CheckJobsFilter(data, 2, 6, 22) then
            return false
          end
        elseif activitytype == activitytypeText3 then
          if not CheckPVPJobsFilter(data, 3, 7) then
            return false
          end
        elseif activitytype == activitytypeText4 then
          --来自白描MeetingStone_Happy的修改
          local arenatype = activity:GetName()
          if arenatype == activitytypeText5 then
            if not CheckPVPJobsFilter(data, 1, 2) then
              return false
            end
          end
          if arenatype == activitytypeText6 then
            if not CheckPVPJobsFilter(data, 1, 3) then
              return false
            end
          end
        end
      end


      return activity:Match(...)
    end)

    ActivityList:InitHeader {
      {
        key = '@',
        text = '@',
        style = 'ICON:20:20',
        width = 30,
        --enableMouse = true,
        iconHandler = function(activity)
          if activity:IsUnusable() then
            return
          elseif activity:IsSelf() then
            return [[Interface\AddOns\MeetingStone\Media\Icons]], 0.25, 0.375, 0, 1
          elseif activity:IsInActivity() then
            return [[Interface\AddOns\MeetingStone\Media\Icons]], 0.375, 0.5, 0, 1
          elseif activity:IsApplication() then
            return [[Interface\AddOns\MeetingStone\Media\Icons]], 0.5, 0.625, 0, 1
          elseif activity:IsGoldLeader() then
            return [[Interface\AddOns\MeetingStone\Media\GlodLeaderIcon]], 0.0, 1.0, 0, 1
          elseif activity:IsSilverLeader() then
            return [[Interface\AddOns\MeetingStone\Media\SilverLeaderIcon]], 0.0, 1.0, 0, 1
          elseif activity:IsAnyFriend() then
            return [[Interface\AddOns\MeetingStone\Media\Icons]], 0, 0.125, 0, 1
          end
        end,
        sortHandler = ActivityList:GetSortHandler(),
      }, {
        key = 'Title',
        text = L['活动标题'],
        style = 'LEFT',
        width = 150,
        showHandler = function(activity)
            return activity:GetSummary(), NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b
        end,
      }, {
        key = 'ActivityName',
        text = L['活动类型'],
        style = 'LEFT',
        width = 140,
        showHandler = function(activity)
          local activeName = activity:GetName()
          activeName = string.gsub(activeName, "塔扎维什：索·莉亚的宏图", "塔扎维什：宏图")
          activeName = string.gsub(activeName, "塔扎维什：琳彩天街", "塔扎维什：天街")
          activeName = string.gsub(activeName, "恆龍黎明：葛拉克朗殞命之地", "恆龍黎明-殞命-上")
          activeName = string.gsub(activeName, "恆龍黎明：姆多茲諾高地", "恆龍黎明-高地-下")
          activeName = string.gsub(activeName, "永恒黎明：迦拉克隆的陨落", "永恒黎明-陨落-上")
          activeName = string.gsub(activeName, "永恒黎明：姆诺兹多的崛起", "永恒黎明-崛起-下")
          if activity:IsUnusable() then
            return activeName, GRAY_FONT_COLOR.r, GRAY_FONT_COLOR.g, GRAY_FONT_COLOR.b
          elseif activity:IsAnyFriend() then
            return activeName, BATTLENET_FONT_COLOR.r, BATTLENET_FONT_COLOR.g,
            BATTLENET_FONT_COLOR.b
          else
            return activeName, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b
          end
        end,
        sortHandler = function(activity)
          return activity:GetTypeSortValue()
        end,
        formatHandler = function(grid, activity)
          if activity:IsDelisted() or activity:IsApplication() then
            grid:GetParent():SetSelectable(false)

            if activity == ActivityList:GetSelectedItem() then
              ActivityList:SetSelected(nil)
            end
          else
            grid:GetParent():SetSelectable(true)
          end
        end,
      },
      {
        key = 'MemberRole',
        text = L['成员'],
        width = 135,
        class = Addon:GetClass('MemberDisplay'),
        formatHandler = function(grid, activity)
          grid:SetActivity(activity)
        end,
        sortHandler = function(activity)
          return activity:GetMaxMembers() - activity:GetNumMembers()
        end,
      },
      {
        key = 'ItemLeave',
        text = L['要求'],
        width = 40,
        textHandler = function(activity)
          local itemLevel = activity:GetItemLevel()
          if itemLevel == 0 then
            return NONE, GRAY_FONT_COLOR.r, GRAY_FONT_COLOR.g, GRAY_FONT_COLOR.b
          else
            local color = activity:IsUnusable() and GRAY_FONT_COLOR or activity:IsItemLevelValid() and
              GREEN_FONT_COLOR or RED_FONT_COLOR
            return floor(itemLevel), color.r, color.g, color.b
          end
          -- end
        end,
        sortHandler = function(activity)
          return 0xFFFF - activity:GetItemLevel()
        end,
      }, {
        key = 'Leader',
        text = L['团长'],
        style = 'LEFT',
        width = 100,
        showHandler = function(activity)
          local rstColor = HIGHLIGHT_FONT_COLOR
          local text = (activity:GetLeaderShort() or '')

          if activity:IsUnusable() then
            rstColor = GRAY_FONT_COLOR
            text = activity:GetLeaderShort()
          elseif Profile:GetEnableLeaderColor() then
            local role, class, classLocalized, specLocalized = LfgService:GetSearchResultMemberInfo(
              activity:GetID(), 1)
            if class and RAID_CLASS_COLORS[class] then
              rstColor = RAID_CLASS_COLORS[class]
            end
          end

          return text, rstColor.r, rstColor.g, rstColor.b
        end,
      },
      {
        key = 'LeaderScore',
        text = L['分数'],
        width = 50,
        textHandler = function(activity)
          if activity:IsArenaActivity() then
            local pvpRating = activity:GetLeaderPvpRating()
            if pvpRating == 0 then
              return NONE, GRAY_FONT_COLOR.r, GRAY_FONT_COLOR.g, GRAY_FONT_COLOR.b
            else
              local color = activity:IsUnusable() and GRAY_FONT_COLOR or activity:IsPvPRatingValid() and
                GREEN_FONT_COLOR or RED_FONT_COLOR
              return floor(pvpRating), color.r, color.g, color.b
            end
          else
            local score = activity:GetLeaderScore()
            if not score or score == 0 then
              return NONE, GRAY_FONT_COLOR.r, GRAY_FONT_COLOR.g, GRAY_FONT_COLOR.b
            else
              local color = C_ChallengeMode.GetDungeonScoreRarityColor(score) or HIGHLIGHT_FONT_COLOR
              return score, color.r, color.g, color.b
            end
          end
        end,
        sortHandler = function(activity)
          if activity:IsArenaActivity() then
            return 0xFFFF - activity:GetLeaderPvpRating()
          else
            return 0xFFFF - activity:GetLeaderScore()
          end
        end,
      }, {
        key = 'Summary',
        text = L['说明'],
        width = 208,
        class = Addon:GetClass('SummaryGrid'),
        formatHandler = function(grid, activity)
          grid:SetActivity(activity)
        end,
      },
    }
    ActivityList:SetHeaderPoint('BOTTOMLEFT', ActivityList, 'TOPLEFT', -2, 2)

    ActivityList:SetCallback('OnRefresh', function(ActivityList)
      local shownCount = ActivityList:GetShownCount()
      if shownCount > 0 then
        self.NoResultBlocker:SetPoint('TOP', ActivityList:GetButton(shownCount), 'BOTTOM')
      else
        self.NoResultBlocker:SetPoint('TOP')
      end
      self.ActivityTotals:SetFormattedText(L['活动总数：%d/%d'], ActivityList:GetItemCount(), LfgService:GetActivityDealListCount())
    end)

    ActivityList:SetCallback('OnSelectChanged', function(_, _, activity)
      self:UpdateSignUpButton(activity)
    end)

    ActivityList:SetCallback('OnItemEnter', function(_, _, activity)
      MainPanel:OpenActivityTooltip(activity)
    end)
    ActivityList:SetCallback('OnItemLeave', function()
      MainPanel:CloseTooltip()
    end)
    ActivityList:SetCallback('OnItemMenu', function(_, itemButton, activity)
      self:ToggleActivityMenu(itemButton, activity)
    end)
    ActivityList:SetCallback('OnGridClick_operate', function(_, button, activity)
      self:OpenVoiceRoom(activity)
    end)

    ActivityList:SetCallback('OnItemFormatted', function(_, button, item)
      ActivityList:OnItemFormatted(button, item)
      local Leader = item:GetLeader()
      if not Leader then
        return
      end
      if not string.find(Leader, "-") then
        Leader = Leader .. '-' .. GetRealmName()
      end
      local regimentData = GetRegimentData(Leader)
      if not button.SameInstanceBgLeft then

        local iconFrame = CreateFrame("Frame", nil, button)
        iconFrame:SetSize(968, 32)
        iconFrame:SetPoint("CENTER")
        button.SameInstanceBgLeft = iconFrame:CreateTexture(nil, "ARTWORK")
        button.SameInstanceBgLeft:SetAllPoints()
        button.SameInstanceBgLeft:SetTexCoord(0, 0.5253, 0, 0.5625)
      end
      if regimentData and regimentData.bgID ~= nil and regimentData.bgID ~= 0 then
        local activityInfo = C_LFGList.GetActivityInfoTable(item:GetActivityID())
        if regimentData.bgID == 100 and activityInfo and activityInfo.displayType ~= Enum.LFGListDisplayType.RoleEnumerate then
          button.SameInstanceBgLeft:Hide()
        else
          button.SameInstanceBgLeft:SetTexture("Interface/AddOns/MeetingStone/Media/ProgressBg/ProgressBg" .. regimentData.bgID)
          button.SameInstanceBgLeft:Show()
        end
      else
        button.SameInstanceBgLeft:Hide()
      end
    end)
  end

  local SearchingBlocker = CreateFrame('Frame', nil, self)
  do
    SearchingBlocker:Hide()
    SearchingBlocker:SetAllPoints(self)
    SearchingBlocker:SetScript('OnShow', function()
      ActivityList:GetScrollChild():Hide()
    end)
    SearchingBlocker:SetScript('OnHide', function(SearchingBlocker)
      ActivityList:GetScrollChild():Show()
      SearchingBlocker:Hide()
    end)

    local Spinner = CreateFrame('Frame', nil, SearchingBlocker, 'LoadingSpinnerTemplate')
    do
      Spinner:SetPoint('CENTER')
      Spinner.Anim:Play()
    end

    local Label = SearchingBlocker:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
    do
      Label:SetPoint('BOTTOM', Spinner, 'TOP')
      Label:SetText(SEARCHING)
    end
  end

  local SignUpButton = CreateFrame('Button', nil, self, 'UIPanelButtonTemplate')
  do
    GUI:Embed(SignUpButton, 'Tooltip')
    SignUpButton:SetTooltipAnchor('ANCHOR_TOP')
    SignUpButton:SetSize(120, 22)
    SignUpButton:SetPoint('BOTTOM', MainPanel, 'BOTTOM', 0, 4)
    SignUpButton:SetText(L['申请加入'])
    SignUpButton:Disable()
    SignUpButton:SetMotionScriptsWhileDisabled(true)
    SignUpButton:SetScript('OnClick', function()
      self:SignUp(self.ActivityList:GetSelectedItem())
      LogStatistics:InsertLog({ time(), 1, self.ActivityList:GetSelectedItem(), GetActivityCategoryName(self.ActivityList:GetSelectedItem()) })
    end)
    SignUpButton:SetScript('OnShow', function()
      self:UpdateSignUpButton(self.ActivityList:GetSelectedItem())
    end)
    MagicButton_OnLoad(SignUpButton)
  end

  local NoResultBlocker = CreateFrame('Frame', nil, self)
  do
    NoResultBlocker:SetPoint('BOTTOMLEFT')
    NoResultBlocker:SetPoint('BOTTOMRIGHT')
    NoResultBlocker:SetPoint('TOP')
    NoResultBlocker:Hide()

    local Label = NoResultBlocker:CreateFontString(nil, 'ARTWORK', 'GameFontDisable')
    do
      Label:SetPoint('CENTER', 0, 20)
    end

    local Button = CreateFrame('Button', nil, NoResultBlocker, 'UIPanelButtonTemplate')
    do
      Button:SetPoint('CENTER', 0, -20)
      Button:SetSize(120, 22)
      Button:SetText(L['创建活动'])
      Button:SetScript('OnClick', function()
        ToggleCreatePanel(self.ActivityDropdown:GetValue())
      end)
    end

    NoResultBlocker.Label = Label
    NoResultBlocker.Button = Button
  end

  local ActivityLabel = self:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
  do
    ActivityLabel:SetPoint('TOPLEFT', MainPanel, 'TOPLEFT', 70, -30)
    ActivityLabel:SetText(L['活动类型'])
  end

  local ActivityDropdown = GUI:GetClass('Dropdown'):New(self)
  do
    ActivityDropdown:SetPoint('TOPLEFT', ActivityLabel, 'BOTTOMLEFT', 0, -5)
    ActivityDropdown:SetSize(170, 26)
    ActivityDropdown:SetMaxItem(20)
    ActivityDropdown:SetDefaultValue(0)
    ActivityDropdown:SetDefaultText(L['请选择活动类型'])
    ActivityDropdown:SetCallback('OnSelectChanged', function(_, data, ...)
      if not BrowsePanel.ActivityDropdown:GetItem() or BrowsePanel.ActivityDropdown:GetItem().value ~= data.value then
        BrowsePanel.ActivityDropdown:SetItem(data)
      end
      if not self:InSet() then
        if data.activityId then
          C_LFGList.SetSearchToActivity(data.activityId)
          self:StartSet()
          self.ActivityDropdown:SetValue(data.value)
          if BrowsePanel.ActivityDropdown and data.value ~= BrowsePanel.ActivityDropdown:GetValue() then
            BrowsePanel.ActivityDropdown:SetValue(data.value)
          end
          self:EndSet()
        else
          C_LFGList.ClearSearchTextFields()
        end
      end
    end)
  end

  local RefreshButton = Addon:GetClass('RefreshButton'):New(self)
  do
    RefreshButton:SetPoint('TOPRIGHT', MainPanel, 'TOPRIGHT', -180, -38)
    RefreshButton:SetTooltip(LFG_LIST_SEARCH_AGAIN)
    RefreshButton:SetScript('OnClick', function()
      self:DoSearch()
    end)
    RefreshButton:HookScript('OnEnable', function(RefreshButton)
      RefreshButton:SetScript('OnUpdate', nil)
      RefreshButton:SetText(REFRESH)
    end)
    RefreshButton:HookScript('OnDisable', function(RefreshButton)
      RefreshButton:SetScript('OnUpdate', RefreshButton.OnUpdate)
    end)
    RefreshButton.OnUpdate = function(RefreshButton, elasped)
      RefreshButton:SetText(format(D_SECONDS, ceil(self:TimeLeft(self.disableRefreshTimer))))
    end
  end

  local ExSearchButton = CreateFrame('Button', nil, self, 'UIMenuButtonStretchTemplate')
  do
    GUI:Embed(ExSearchButton, 'Tooltip')
    ExSearchButton:SetTooltipAnchor('ANCHOR_RIGHT')
    ExSearchButton:SetTooltip(L['大秘境'])
    ExSearchButton:SetSize(83, 31)
    ExSearchButton:SetPoint('LEFT', RefreshButton, 'RIGHT', 0, 0)
    ExSearchButton:SetText(L['大秘境'])
    ExSearchButton:SetNormalFontObject('GameFontNormal')
    ExSearchButton:SetHighlightFontObject('GameFontHighlight')
    ExSearchButton:SetDisabledFontObject('GameFontDisable')

    ExSearchButton:SetScript('OnClick', function()
       BrowsePanel.ExSearchButton:Click()
    end)
  end

  local AdvButton = CreateFrame('Button', nil, self, 'UIMenuButtonStretchTemplate')
  do
    GUI:Embed(AdvButton, 'Tooltip')
    AdvButton:SetTooltipAnchor('ANCHOR_RIGHT')
    AdvButton:SetTooltip(L['高级过滤'])
    AdvButton:SetSize(83, 31)
    AdvButton:SetPoint('LEFT', ExSearchButton, 'RIGHT', 0, 0)
    AdvButton:SetText(L['高级过滤'])
    AdvButton:SetNormalFontObject('GameFontNormal')
    AdvButton:SetHighlightFontObject('GameFontHighlight')
    AdvButton:SetDisabledFontObject('GameFontDisable')
    AdvButton:SetScript('OnClick', function()
      BrowsePanel.AdvButton:Click()
    end)
  end

  local ActivityTotals = self:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightRight')
  do
    ActivityTotals:SetPoint('BOTTOMRIGHT', MainPanel, -7, 7)
    ActivityTotals:SetFormattedText(L['活动总数：%d/%d'], 0, 0)
  end

  self.ActivityList = ActivityList
  self.ActivityDropdown = ActivityDropdown
  self.NoResultBlocker = NoResultBlocker
  self.SearchingBlocker = SearchingBlocker
  self.SignUpButton = SignUpButton
  self.ActivityTotals = ActivityTotals
  self.RefreshButton = RefreshButton
  self.SearchBox = LFGListFrame.SearchPanel.SearchBox

  self:RegisterEvent('LFG_LIST_AVAILABILITY_UPDATE')

  self:RegisterMessage('MEETINGSTONE_ACTIVITIES_RESULT_RECEIVED')
  self:RegisterMessage('MEETINGSTONE_ACTIVITIES_RESULT_UPDATED')

  self:RegisterMessage('MEETINGSTONE_SETTING_CHANGED_packedPvp', 'LFG_LIST_AVAILABILITY_UPDATE')

  self:RegisterMessage('MEETINGSTONE_OPEN')

  self:SetScript('OnShow', self.OnShow)
  self:SetScript('OnHide', self.OnHide)

end


function DealBrowsePanel:LFG_LIST_AVAILABILITY_UPDATE()
  self.ActivityDropdown:SetMenuTable(GetActivitesMenuTable(ACTIVITY_FILTER_BROWSE))
  self.ActivityDropdown:SetValue('6-0-0-0')
end

function DealBrowsePanel:MEETINGSTONE_ACTIVITIES_RESULT_UPDATED()
  self.ActivityList:Refresh()
end

function DealBrowsePanel:MEETINGSTONE_ACTIVITIES_RESULT_RECEIVED(event, isFailed)
  self.lastReceived = time()
  self.SearchingBlocker:Hide()
  local resultCount = LfgService:GetActivityDealListCount()

  self.NoResultBlocker:SetShown(resultCount == 0)
  self.NoResultBlocker.Label:SetText(isFailed and [[|TInterface\DialogFrame\UI-Dialog-Icon-AlertNew:30|t  ]] ..
    LFG_LIST_SEARCH_FAILED or LFG_LIST_NO_RESULTS_FOUND)
  self.NoResultBlocker.Button:SetShown(not isFailed)
  self.ActivityList:Refresh()
end


function DealBrowsePanel:CheckSignUpStatus(activity, noCheckActivity)
  local _, numActiveApplications = C_LFGList.GetNumApplications()
  local messageApply = LFGListUtil_GetActiveQueueMessage(true)
  local availTank, availHealer, availDPS = C_LFGList.GetAvailableRoles()
  if messageApply then
    return false, messageApply
  elseif not LFGListUtil_IsAppEmpowered() then
    return false, LFG_LIST_APP_UNEMPOWERED
  elseif IsInGroup(LE_PARTY_CATEGORY_HOME) and C_LFGList.IsCurrentlyApplying() then
    return false, LFG_LIST_APP_CURRENTLY_APPLYING
  elseif numActiveApplications >= MAX_LFG_LIST_APPLICATIONS then
    return false, string.format(LFG_LIST_HIT_MAX_APPLICATIONS, MAX_LFG_LIST_APPLICATIONS)
  elseif GetNumGroupMembers(LE_PARTY_CATEGORY_HOME) > MAX_PARTY_MEMBERS + 1 then
    return false, LFG_LIST_MAX_MEMBERS
  elseif not (availTank or availHealer or availDPS) then
    return false, LFG_LIST_MUST_CHOOSE_SPEC
  elseif GroupHasOfflineMember(LE_PARTY_CATEGORY_HOME) then
    return false, LFG_LIST_OFFLINE_MEMBER
  elseif activity or noCheckActivity then
    return true, nil
  else
    return false, LFG_LIST_SELECT_A_SEARCH_RESULT
  end
end

function DealBrowsePanel:UpdateSignUpButton(activity)
  local usable, reason = self:CheckSignUpStatus(activity)

  self.SignUpButton:SetEnabled(usable)
  self.SignUpButton:SetTooltip(reason)
end

function DealBrowsePanel:SignUp(activity)
  if activity then
    LFGListApplicationDialog_Show(LFGListApplicationDialog, activity:GetID())
  end
end

function DealBrowsePanel:DoSearch()
  self.SearchingBlocker:Show()
  self.NoResultBlocker:Hide()
  self.RefreshButton:Disable()
  if self.MD and #self.MD ~= 0 then
    for i, box in ipairs(self.MD) do
      box.Check:Disable()
    end
  end
  self:Search()
  self:CancelTimer(self.disableRefreshTimer)
  self.disableRefreshTimer = self:ScheduleTimer('OnRefreshTimer', 3)
end

function DealBrowsePanel:Search()
  if self:InSet() then
    return
  end
  if self.searchedInFrame then
    return
  end
  local activityItem = self.ActivityDropdown:GetItem()
  if not activityItem then
    return
  end

  local categoryId = activityItem.categoryId
  local baseFilter = activityItem.baseFilter
  local searchCode = activityItem.value
  local activityId = activityItem.activityId

  if not categoryId or not MainPanel:IsVisible() then
    return
  end

  if self.SearchBox:GetText() ~= activityItem.fullName then
    activityId = nil
  end

  Profile:SetLastSearchCode(searchCode)
  LfgService:Search(categoryId, baseFilter, activityId)


  self.searchTimer = nil
  self.searchedInFrame = true

  C_Timer.After(0, function()
    self.searchedInFrame = nil
  end)
end

function DealBrowsePanel:OnShow()
  -- self.AutoCompleteFrame:SetParent(self)
  -- self.AutoCompleteFrame:SetFrameLevel(self:GetFrameLevel() + 100)

  self.SearchBox:ClearAllPoints()
  self.SearchBox:SetParent(self)
  self.SearchBox:SetPoint('LEFT', self.ActivityDropdown, 'RIGHT', 20, 0)
  self.SearchBox:SetWidth(220)
end


function DealBrowsePanel:GetSearchCode(fullName, mode, loot, customId)
  if loot == 0 then
    loot = nil
  end
  if mode == 0 then
    mode = nil
  end
  if customId == 0 then
    customId = nil
  end
  if fullName and fullName:trim() == '' then
    fullName = nil
  end
  loot = loot and rawget(ACTIVITY_LOOT_LONG_NAMES, loot)
  mode = mode and rawget(ACTIVITY_MODE_NAMES, mode)

  return format('%s %s %s', fullName and format('%s%s', customId and '-' or '', fullName) or '',
    loot and format('-%s-', loot) or '', mode and format('-%s-', mode) or '')
end

function DealBrowsePanel:OnRefreshTimer()
  self.RefreshButton:Enable()
  if self.MD and #self.MD ~= 0 then
    for i, box in ipairs(self.MD) do
      box.Check:Enable()
    end
  end
end

function DealBrowsePanel:ToggleActivityMenu(anchor, activity)
  GUI:ToggleMenu(anchor, {
    {
      text = activity:GetName(),
      isTitle = true,
      notCheckable = true,
    },
    {
      text = WHISPER_LEADER,
      func = function()
        ChatFrame_SendTell(activity:GetLeader())
      end,
      disabled = not activity:GetLeader(), -- or not activity:IsApplication(),
      tooltipTitle = not activity:IsApplication() and WHISPER,
      tooltipText = not activity:IsApplication() and LFG_LIST_MUST_SIGN_UP_TO_WHISPER,
      tooltipOnButton = true,
      tooltipWhileDisabled = true,
    },
    {
      --20220603 易安玥 修改到新的举报菜单
      text = LFG_LIST_REPORT_GROUP_FOR,
      func = function()
        LFGList_ReportListing(activity:GetID(), activity:GetLeader());
        LFGListSearchPanel_UpdateResultList(LFGListFrame.SearchPanel);
      end,

    },
    {
      --20220620 易安玥 增加举报广告
      text = REPORT_GROUP_FINDER_ADVERTISEMENT,
      notCheckable = true,
      func = function()
        LFGList_ReportAdvertisement(activity:GetID(), activity:GetLeader());
        LFGListSearchPanel_UpdateResultList(LFGListFrame.SearchPanel);
      end,
    },
    {
      text = CANCEL,
    },
  }, 'cursor')
end

function DealBrowsePanel:GetCurrentActivity()
  return self.ActivityDropdown:GetItem()
end

function DealBrowsePanel:MEETINGSTONE_OPEN()
  if not LfgService:IsDirty() and self.lastReceived and time() - self.lastReceived < 300 then
    return
  end
  self:DoSearch()
end

function DealBrowsePanel:StartSet()
  self.inSet = true
end

function DealBrowsePanel:EndSet()
  self.inSet = nil
  self:DoSearch()
end

function DealBrowsePanel:InSet()
  return self.inSet
end


function DealBrowsePanel:GetFilters()
  local filters = {}
  for _, box in ipairs(self.filters) do
    filters[box.key] = {
      min = box.MinBox:GetNumber(),
      max = box.MaxBox:GetNumber(),
      enable = not not box.Check:GetChecked(),
    }
  end
  return filters
end

_G.MeetingStone_DealBrowsePanel = DealBrowsePanel
