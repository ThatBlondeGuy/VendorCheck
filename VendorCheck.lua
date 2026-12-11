-- At a vendor: offer to sell soulbound items, bag items whose auction price is close
-- to the vendor price, and items worth too little in total to bother auctioning.
-- Rules: nothing is sold without a click; only the exact item shown is sold, and only
-- while the vendor window is open. If anything is unknown, the item is not offered.
local ADDON = "VendorCheck"
local DEFAULT_ROWS, MIN_ROWS, MAX_ROWS = 5, 3, 20
local DEFAULT_MINIMUM = 1000 -- copper: 10 silver
-- Choices for the minimum auction value, in copper. 0 turns it off.
local MINIMUMS = { 0, 50, 100, 200, 500, 1000, 1500, 2000, 2500, 5000, 10000, 20000, 50000 }
local MAX_AGE = 3      -- days since the item was last seen on the auction house
local SELL_GAP = 0.2   -- seconds between stacks
local SETTLE = 0.4     -- clicks ignored this long after rows move
local ICON = 20        -- item and indicator icons are the same size
local DISENCHANT = 13262
local DEFAULT_NEAR, NEAR_MIN, NEAR_MAX = 80, 50, 150 -- percent of vendor price a disenchant must reach to be listed
local MODES = { auto = true, always = true, off = true }
-- Columns that can be sorted: the value each row is ranked by (nil sorts last).
local SORTS = {
  count = function(e) return e.count end,
  auction = function(e) return e.auction and e.auction * e.count end,
  sell = function(e) return e.sell * e.count end,
  gap = function(e) return e.auction and e.auction / e.sell end,
}
-- Weapons and armour that can't be disenchanted despite their quality.
local NO_DISENCHANT = { [11287] = true, [11288] = true, [11289] = true, [11290] = true,
  [20406] = true, [20407] = true, [20408] = true }

-- Profession and gathering tools: the game's own tool items (build 1.60.1), plus camp
-- supplies, Thieves' Tools, Salt Shaker and Chef's Knife.
local TOOLS = {}
for _, id in ipairs({ 2901, 4470, 4471, 5060, 5956, 6206, 6218, 6219, 6339, 7005, 9149, 10498,
  11130, 11145, 13503, 15846, 16207, 259229, 260811, 269716, 273636, 285280, 285281 }) do
  TOOLS[id] = true
end

-- A subcategory: saved key, label, item class, then the subclasses it covers.
local function sub(key, name, class, ...)
  local match = {}
  for _, subclass in ipairs({ ... }) do match[#match + 1] = { class, subclass } end
  return { key = key, name = name, match = match }
end

-- Kinds of item that can be ticked as "never list". A match is { classID, subclassID };
-- without a subclass it covers the whole class. Nothing is ticked to begin with.
local KINDS = {
  { key = "tools", name = "Tools and fishing poles", ids = TOOLS, match = { { 2, 20 } } },
  { key = "reagents", name = "Reagents", match = { { 5 }, { 15, 1 } } },
  { key = "use", name = "Consumables", match = { { 0 } }, subs = {
    sub("use.potion", "Potions", 0, 1), sub("use.elixir", "Elixirs", 0, 2),
    sub("use.flask", "Flasks", 0, 3), sub("use.scroll", "Scrolls", 0, 4),
    sub("use.food", "Food and drink", 0, 5), sub("use.bandage", "Bandages", 0, 7),
    sub("use.explosive", "Explosives", 0, 0), sub("use.device", "Devices", 0, 14),
    sub("use.enhance", "Item enhancements", 0, 6, 15), sub("use.other", "Other", 0, 8) } },
  { key = "craft", name = "Crafting materials", match = { { 7 } }, subs = {
    sub("craft.cloth", "Cloth", 7, 5), sub("craft.leather", "Leather", 7, 6),
    sub("craft.metal", "Metal and stone", 7, 7), sub("craft.herb", "Herbs", 7, 9),
    sub("craft.cooking", "Cooking", 7, 8), sub("craft.elemental", "Elemental", 7, 10),
    sub("craft.enchanting", "Enchanting", 7, 12), sub("craft.parts", "Parts", 7, 1),
    sub("craft.other", "Other", 7, 0, 2, 11) } },
  { key = "weapon", name = "Weapons", match = { { 2 } }, subs = {
    sub("weapon.axe", "Axes", 2, 0, 1), sub("weapon.mace", "Maces", 2, 4, 5),
    sub("weapon.sword", "Swords", 2, 7, 8), sub("weapon.dagger", "Daggers", 2, 15),
    sub("weapon.staff", "Staves", 2, 10), sub("weapon.polearm", "Polearms and spears", 2, 6, 17),
    sub("weapon.fist", "Fist weapons", 2, 13), sub("weapon.bow", "Bows and crossbows", 2, 2, 18),
    sub("weapon.gun", "Guns", 2, 3), sub("weapon.thrown", "Thrown", 2, 16),
    sub("weapon.wand", "Wands", 2, 19), sub("weapon.other", "Other", 2, 9, 14) } },
  { key = "armour", name = "Armour", match = { { 4 } }, subs = {
    sub("armour.cloth", "Cloth", 4, 1), sub("armour.leather", "Leather", 4, 2),
    sub("armour.mail", "Mail", 4, 3), sub("armour.plate", "Plate", 4, 4),
    sub("armour.shield", "Shields", 4, 6), sub("armour.cosmetic", "Cosmetic", 4, 5),
    sub("armour.relic", "Librams, idols and totems", 4, 7, 8, 9),
    sub("armour.other", "Rings, necks, trinkets and other", 4, 0) } },
  { key = "recipe", name = "Recipes", match = { { 9 } }, subs = {
    sub("recipe.book", "Books", 9, 0), sub("recipe.alchemy", "Alchemy", 9, 6),
    sub("recipe.blacksmithing", "Blacksmithing", 9, 4), sub("recipe.cooking", "Cooking", 9, 5),
    sub("recipe.enchanting", "Enchanting", 9, 8), sub("recipe.engineering", "Engineering", 9, 3),
    sub("recipe.firstaid", "First aid", 9, 7), sub("recipe.fishing", "Fishing", 9, 9),
    sub("recipe.leatherworking", "Leatherworking", 9, 1), sub("recipe.tailoring", "Tailoring", 9, 2) } },
  { key = "ammo", name = "Ammunition", match = { { 6 }, { 11 } }, subs = {
    sub("ammo.arrow", "Arrows", 6, 2), sub("ammo.bullet", "Bullets", 6, 3),
    { key = "ammo.quiver", name = "Quivers and ammo pouches", match = { { 11 } } } } },
  { key = "bag", name = "Bags", match = { { 1 } }, subs = {
    sub("bag.plain", "Ordinary bags", 1, 0), sub("bag.soul", "Soul bags", 1, 1),
    sub("bag.herb", "Herb bags", 1, 2), sub("bag.enchanting", "Enchanting bags", 1, 3),
    sub("bag.mining", "Mining bags", 1, 6), sub("bag.leatherworking", "Leatherworking bags", 1, 7),
    sub("bag.reagent", "Reagent bags", 1, 11) } },
}

-- Every tickable key, parents and subcategories alike.
local SPECS = {}
for _, kind in ipairs(KINDS) do
  SPECS[kind.key] = kind
  for _, child in ipairs(kind.subs or {}) do SPECS[child.key] = child end
end

local ItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local ItemIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
local ItemInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local Coins = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString

local db, window, dismissed, merchantOpen
-- Settings are per character, all in one account table so one can copy another.
local me, account
local options, category, open, openOptions
local queue, ticker = {}, nil
local neverPage, refreshNever, refreshOptions, changed
local settledAt, shownKey = 0, ""
local refresh

local WHERE = "Options > AddOns > VendorCheck"

local function say(msg)
  print("|cff33ff99VendorCheck|r: " .. msg)
end

-- "off" is also kept in db.hidden, which versions up to 1.7 read.
local function setMode(mode)
  db.mode, db.hidden = mode, mode == "off"
end

local function matches(spec, id, classID, subclassID)
  if spec.ids and spec.ids[id] then return true end
  for _, match in ipairs(spec.match) do
    if match[1] == classID and (match[2] == nil or match[2] == subclassID) then return true end
  end
  return false
end

-- True when the item is of a kind ticked as "never list".
local function skipped(id, classID, subclassID)
  for key in pairs(db.skip) do
    if SPECS[key] and matches(SPECS[key], id, classID, subclassID) then return true end
  end
  return false
end

-- Where an item sits among the kinds, as a sort order and a heading.
local function groupOf(id)
  local classID, subclassID
  if ItemInstant then classID, subclassID = select(6, ItemInstant(id)) end
  for order, kind in ipairs(KINDS) do
    if matches(kind, id, classID, subclassID) then
      for index, child in ipairs(kind.subs or {}) do
        if matches(child, id, classID, subclassID) then
          return order * 100 + index, kind.name .. ": " .. child.name
        end
      end
      return order * 100, kind.name
    end
  end
  return 100000, "Other"
end

-- Items any quest in the log asks for are never offered; each name maps to the
-- quests wanting it. Returns nil while any quest's needs are unknown, with the reason
-- as well when fewer quests could be read than are held.
local function questItems()
  local wanted, read = {}, 0
  local entries, total = C_QuestLog.GetNumQuestLogEntries()
  for index = 1, entries do
    local info = C_QuestLog.GetInfo(index)
    if info and not info.isHeader then
      read = read + 1
      local objectives = C_QuestLog.GetQuestObjectives(info.questID)
      if not objectives then return nil end
      for _, objective in ipairs(objectives) do
        if objective.type == "item" then
          -- Chinese clients write a full-width colon.
          local text = (objective.text or ""):gsub("\239\188\154", ":")
          local name = text:match("^%s*%d+%s*/%s*%d+%s+(.-)%s*$")
            or text:match("^%s*(.-)%s*:%s*%d+%s*/%s*%d+%s*$")
          if not name or name == "" then return nil end
          wanted[name] = wanted[name] or {}
          table.insert(wanted[name], { id = info.questID, title = info.title, text = text,
            have = objective.numFulfilled, need = objective.numRequired })
        end
      end
    end
  end
  if total and read < total then
    return nil, "Only " .. read .. " of " .. total .. " quests read. Open every quest log heading."
  end
  return wanted
end

local function isEnchanter()
  local known = IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellKnown)
  return known ~= nil and known(DISENCHANT) == true
end

local function canDisenchant(id, quality, classID, slot)
  return quality >= 2 and quality <= 4 and (classID == 2 or classID == 4)
    and slot ~= "INVTYPE_BODY" and slot ~= "INVTYPE_TABARD" and not NO_DISENCHANT[id]
end

-- Auctionator's estimate from material prices; nil or 0 means it has none.
local function disenchantValue(link)
  local ok, value = pcall(Auctionator.API.v1.GetDisenchantPriceByItemLink, ADDON, link)
  if ok and value and value > 0 then return value end
end

-- Average worth of one disenchant: Disenchant Buddy's results at auction prices.
-- Nil when it isn't installed or doesn't know the item. The second value is true
-- when a material has no price, which makes the first only a lower bound.
local function buddyValue(link)
  local ok, value, unpriced = pcall(function()
    local results = DisenchantBuddy.API.v1.GetDisenchantResults(ADDON, link)
    if not results or #results == 0 then return end
    local sum, missing = 0, false
    for _, result in ipairs(results) do
      local price = Auctionator.API.v1.GetAuctionPriceByItemID(ADDON, result.itemId)
      if price then
        sum = sum + price * result.probability / 100
          * (result.minQuantity + result.maxQuantity) / 2
      else
        missing = true
      end
    end
    return math.floor(sum + 0.5), missing
  end)
  if ok then return value, unpriced end
end

-- Flags an item worth disenchanting. With an average to go on, only when it comes
-- close to the vendor price or beats it; whenever that can't be told, it is flagged.
local function markDisenchant(entry)
  local value, unpriced = buddyValue(entry.link)
  if not value then
    entry.disenchant = true
    entry.shards = disenchantValue(entry.link)
  elseif unpriced or value * 100 >= entry.sell * db.near then
    entry.disenchant, entry.average = true, true
    entry.shards, entry.unpriced = value, unpriced
  end
end

local function candidates()
  local found, byKey = {}, {}
  local quest, why = questItems()
  if not quest then return found, true, why end
  for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local held = C_Container.GetContainerItemInfo(bag, slot)
      if held and held.hyperlink and not held.hasNoValue and not db.never[held.itemID] then
        local link, bound = held.hyperlink, held.isBound == true
        local name, _, quality, _, _, _, _, _, equip, _, sell, classID, subclassID = ItemInfo(link)
        -- Quest items are left alone, as are auctionable items better than blue.
        if name and quality and (bound or quality <= 3) and classID and classID ~= 12
          and sell and sell > 0 and not skipped(held.itemID, classID, subclassID) then
          local key = (bound and "bound " or "") .. link
          local entry = byKey[key]
          if not entry then
            entry = { key = key, link = link, id = held.itemID, name = name, icon = held.iconFileID,
              sell = sell, bound = bound, quality = quality, classID = classID, equip = equip,
              quests = quest[name], count = 0, slots = {} }
            byKey[key] = entry
            found[#found + 1] = entry
          end
          entry.count = entry.count + (held.stackCount or 1)
          entry.slots[#entry.slots + 1] = { bag = bag, slot = slot, link = link,
            count = held.stackCount, bound = bound, name = name, classID = classID,
            subclassID = subclassID }
        end
      end
    end
  end
  -- Judged after every stack is counted, so a total covers all of that item held.
  local list, held, enchanter = {}, {}, isEnchanter()
  for _, entry in ipairs(found) do
    local offer = entry.bound -- soulbound items can only go to a vendor
    if not entry.bound then
      local auction = Auctionator.API.v1.GetAuctionPriceByItemLink(ADDON, entry.link)
      local age = Auctionator.API.v1.GetAuctionAgeByItemLink(ADDON, entry.link)
      if auction and age and age <= MAX_AGE then
        local close = auction <= entry.sell * (100 + db.percent) / 100
        entry.auction = auction
        entry.cheap = not close and auction * entry.count < db.minTotal
        offer = close or entry.cheap
      end
    end
    if offer and entry.quests then
      held[#held + 1] = entry -- shown as a warning, never sold
    elseif offer then
      -- A soulbound item can only be disenchanted by its owner.
      if canDisenchant(entry.id, entry.quality, entry.classID, entry.equip)
        and (not entry.bound or enchanter) then
        markDisenchant(entry)
      end
      list[#list + 1] = entry
    end
  end
  -- Sure sales stay on top, however the rest is sorted: soulbound items, then
  -- anything the vendor pays at least as much for.
  local function tier(e) return e.bound and 1 or e.auction <= e.sell and 2 or 3 end
  local function byDefault(a, b)
    if not a.bound then
      local left, right = a.auction * b.sell, b.auction * a.sell
      if left ~= right then return left < right end
    end
    if a.sell * a.count ~= b.sell * b.count then return a.sell * a.count > b.sell * b.count end
    return a.name < b.name
  end
  local value = SORTS[db.sortKey]
  table.sort(list, function(a, b)
    local first, second = tier(a), tier(b)
    if first ~= second then return first < second end
    if value then
      local x, y = value(a), value(b)
      if x ~= y then
        if x == nil then return false elseif y == nil then return true end
        if db.sortDesc then return x > y else return x < y end
      end
    end
    return byDefault(a, b)
  end)
  table.sort(held, function(a, b) return a.key < b.key end)
  return list, false, nil, held
end

local function stopSelling()
  queue = {}
  if ticker then
    ticker:Cancel()
    ticker = nil
  end
end

local function sellNext()
  -- Using a bag item anywhere but a vendor would equip or consume it.
  if not (merchantOpen and MerchantFrame and MerchantFrame:IsShown()) or (InRepairMode and InRepairMode()) then
    stopSelling()
    return
  end
  local job = table.remove(queue, 1)
  if job then
    local held = C_Container.GetContainerItemInfo(job.bag, job.slot)
    -- A quest may have been taken since the click, so look again before every sale.
    local wanted = questItems()
    if not wanted then
      queue = {}
    elseif held and held.hyperlink == job.link and held.stackCount == job.count
      and not held.isLocked and (held.isBound == true) == job.bound and not db.never[held.itemID]
      and not wanted[job.name] and not skipped(held.itemID, job.classID, job.subclassID) then
      C_Container.UseContainerItem(job.bag, job.slot)
    end
  end
  if #queue == 0 then
    stopSelling()
    settledAt = GetTime() + SETTLE
    refresh()
  end
end

local function sell(entries)
  if ticker or GetTime() < settledAt then return end
  for _, entry in ipairs(entries) do
    if not entry.quests then
      for _, job in ipairs(entry.slots) do
        queue[#queue + 1] = job
      end
    end
  end
  if #queue == 0 then return end
  ticker = C_Timer.NewTicker(SELL_GAP, sellNext)
  sellNext()
end

-- Selling several at once needs a second click if any is soulbound or blue and up, or always if chosen.
local function valuableShown()
  for _, entry in ipairs(window.offered) do
    if entry.bound or entry.quality >= 3 then return true end
  end
  return false
end

local function sellShown()
  if ticker or GetTime() < settledAt then return end
  if #window.offered > 0 and (db.confirm == "always" or valuableShown()) and window.armed ~= shownKey then
    window.armed = shownKey
    settledAt = GetTime() + SETTLE
    refresh()
    return
  end
  window.armed = nil
  sell(window.offered)
end

local function text(parent, font, justify, width)
  local line = parent:CreateFontString(nil, "OVERLAY", font)
  line:SetJustifyH(justify)
  if width then
    line:SetWidth(width)
    line:SetWordWrap(false)
  end
  return line
end

local function button(parent, label, width, onClick)
  local made = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  made:SetSize(width, 22)
  made:SetText(label)
  made:SetScript("OnClick", onClick)
  return made
end

local function hideTooltip() GameTooltip:Hide() end

-- Small icon beside an item name, with its own tooltip.
local function flag(row, x, texture, describe)
  local made = CreateFrame("Button", nil, row)
  made:SetSize(ICON, ICON)
  made:SetPoint("LEFT", x, 0)
  made.icon = made:CreateTexture(nil, "ARTWORK")
  made.icon:SetSize(ICON, ICON)
  made.icon:SetPoint("CENTER", 0, 0)
  made.icon:SetTexture(texture)
  made:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    describe(row.entry)
    GameTooltip:Show()
  end)
  made:SetScript("OnLeave", hideTooltip)
  return made
end

local function describeBound()
  GameTooltip:SetText("Soulbound")
  GameTooltip:AddLine("It can't be auctioned.", 1, 1, 1)
end

local function describeDisenchant(entry)
  GameTooltip:SetText("Can be disenchanted")
  local value = entry.shards
  if value and value > 0 then
    local label = entry.unpriced and "At least, each: "
      or entry.average and "Average value each: " or "Estimated value each: "
    GameTooltip:AddLine(label .. Coins(value), 1, 1, 1)
    if value > entry.sell then
      GameTooltip:AddLine("More than the vendor pays.", 0.4, 1, 0.4)
    elseif not entry.average then
      GameTooltip:AddLine("No more than the vendor pays.", 0.8, 0.8, 0.8)
    elseif not entry.unpriced then
      GameTooltip:AddLine("Close to what the vendor pays, or the same.", 1, 0.82, 0)
    end
  else
    GameTooltip:AddLine("No estimate available.", 0.8, 0.8, 0.8)
  end
  if entry.unpriced then
    GameTooltip:AddLine("A material has no auction price, so it may be worth more.", 1, 0.82, 0, true)
  end
  GameTooltip:AddLine(entry.average and "Disenchant Buddy results at Auctionator prices."
    or "From Auctionator material prices; may differ in Forever.", 0.6, 0.6, 0.6, true)
end

-- Adds Questie's own tooltip for a quest. False if Questie isn't there, isn't
-- ready or doesn't know the quest.
local function questieTooltip(id)
  local before = GameTooltip:NumLines()
  local ok = pcall(function()
    if Questie.started then
      QuestieLoader:ImportModule("QuestieLink"):CreateQuestTooltip("questie:" .. id .. ":0", GameTooltip)
    end
  end)
  return ok and GameTooltip:NumLines() > before
end

local function describeQuest(entry)
  GameTooltip:SetText("Needed for a quest")
  GameTooltip:AddLine("Held back: not sold from here.", 1, 0.82, 0)
  for _, quest in ipairs(entry.quests) do
    GameTooltip:AddLine(" ")
    if not questieTooltip(quest.id) then
      GameTooltip:AddLine(quest.title or ("Quest " .. quest.id), 1, 1, 1)
      GameTooltip:AddLine(quest.text, 0.8, 0.8, 0.8)
    end
  end
end

-- Seconds since Auctionator last started a full scan, or nil if there is none.
local function scanAge()
  local stamp = Auctionator and Auctionator.SavedState and Auctionator.SavedState.TimeOfLastBrowseScan
  if type(stamp) ~= "number" or stamp <= 0 then return nil end
  return math.max(0, time() - stamp)
end

local function describeScan()
  local age = scanAge()
  if not age then return "|cffff4040No auction scan yet|r" end
  local hours = math.floor(age / 3600)
  if hours >= MAX_AGE * 24 then
    return "|cffff4040Prices " .. math.floor(hours / 24) .. " days old|r"
  end
  return "Prices " .. (hours < 1 and "under 1 h" or hours .. " h") .. " old"
end

local function sortBy(key)
  if ticker then return end -- rows must not move while a sale is running
  if db.sortKey ~= key then
    db.sortKey, db.sortDesc = key, true
  elseif db.sortDesc then
    db.sortDesc = false
  else
    db.sortKey, db.sortDesc = nil, false
  end
  refresh()
end

local function makeRow(index)
  local row = CreateFrame("Button", nil, window)
  row:SetSize(600, 22)
  row:SetPoint("TOPLEFT", 8, -48 - (index - 1) * 23)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ICON, ICON)
  row.icon:SetPoint("LEFT", 2, 0)
  local function cell(x, width, justify)
    local line = text(row, "GameFontHighlightSmall", justify, width)
    line:SetPoint("LEFT", x, 0)
    return line
  end
  row.name = cell(26, 168, "LEFT")
  row.bound = flag(row, 196, "Interface\\PetBattles\\PetBattle-LockIcon", describeBound)
  -- Trims the blank edge so the padlock fills its square.
  row.bound.icon:SetTexCoord(0.0546875, 0.9453125, 0.0703125, 0.9453125)
  row.shard = flag(row, 218, "Interface\\Icons\\INV_Enchant_DustStrange", describeDisenchant)
  row.count = cell(236, 32, "RIGHT")
  row.auction = cell(272, 92, "RIGHT") -- both prices are for everything held
  row.vendor = cell(368, 92, "RIGHT")
  row.gap = cell(464, 48, "RIGHT")
  row.sell = button(row, "Sell", 54, function() sell({ row.entry }) end)
  row.sell:SetPoint("LEFT", 520, 0)
  row.never = CreateFrame("Button", nil, row)
  row.never:SetSize(16, 16)
  row.never:SetPoint("LEFT", 580, 0)
  row.never:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
  row.never:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Highlight", "ADD")
  row.never:SetScript("OnClick", function()
    if ticker or GetTime() < settledAt then return end
    db.never[row.entry.id] = row.entry.name
    say(row.entry.name .. " is now ignored. Undo it in " .. WHERE .. ".")
    GameTooltip:Hide()
    settledAt = GetTime() + SETTLE
    refresh()
  end)
  row.never:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Never list this item again")
    GameTooltip:AddLine("Undo it in " .. WHERE, 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  row.never:SetScript("OnLeave", hideTooltip)
  -- A quest item has these in place of the Sell and ignore buttons.
  row.quest = flag(row, 520, "Interface\\GossipFrame\\AvailableQuestIcon", describeQuest)
  row.progress = text(row, "GameFontNormalSmall", "LEFT", 54)
  row.progress:SetPoint("LEFT", 542, 0)
  row:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(self.entry.link)
    GameTooltip:AddLine("Vendor pays " .. Coins(self.entry.sell * self.entry.count)
      .. " for all " .. self.entry.count, 0.4, 1, 0.4)
    if self.entry.count > 1 then
      GameTooltip:AddLine("Each: " .. Coins(self.entry.sell) .. " at the vendor"
        .. (self.entry.bound and "" or ", " .. Coins(self.entry.auction) .. " at auction"), 0.8, 0.8, 0.8)
    end
    if self.entry.quests then
      GameTooltip:AddLine("Needed for a quest, so it isn't sold from here.", 1, 0.82, 0, true)
    elseif self.entry.cheap then
      GameTooltip:AddLine("Listed because all " .. self.entry.count .. " fetch only "
        .. Coins(self.entry.auction * self.entry.count) .. " at auction.", 1, 0.82, 0, true)
    end
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", hideTooltip)
  return row
end

function refresh()
  if not window or not window:IsShown() then return end
  local list, blocked, why, held = candidates()
  held = held or {}
  local shown, keys = {}, {}
  -- Quest items follow the rows for sale and don't count against the row limit.
  local sellable = math.min(db.rows, #list)
  local slots = math.max(db.rows, sellable + #held)
  for index = #window.rows + 1, slots do window.rows[index] = makeRow(index) end
  window:SetHeight(111 + slots * 23)
  for index = 1, #window.rows do
    local entry
    if index <= sellable then entry = list[index] else entry = held[index - sellable] end
    local row = window.rows[index]
    if entry then
      row.entry = entry
      row.icon:SetTexture(entry.icon)
      row.name:SetText(entry.link)
      row.count:SetText(entry.count)
      row.auction:SetText(entry.bound and "-" or Coins(entry.auction * entry.count))
      row.bound:SetShown(entry.bound)
      row.shard:SetShown(entry.disenchant == true)
      -- Lit when disenchanting looks worth more than the vendor price.
      local lit = entry.shards ~= nil and entry.shards > entry.sell
      row.shard.icon:SetDesaturated(not lit)
      row.shard.icon:SetAlpha(lit and 1 or 0.7)
      row.vendor:SetText(Coins(entry.sell * entry.count))
      -- Red when vendoring gets less than the auction price, green otherwise.
      if entry.bound then
        row.gap:SetText("-")
      else
      local percent = math.floor(math.abs(entry.auction / entry.sell - 1) * 100 + 0.5)
      local amount = (percent == 0 and entry.auction ~= entry.sell and "<1" or percent) .. "%"
      if entry.auction > entry.sell then
        -- Cheap items can be many times the vendor price; keep it to the column.
        row.gap:SetText("|cffff4040" .. (percent > 999 and ">999%" or "+" .. amount) .. "|r")
      else
        row.gap:SetText("|cff40ff40" .. (entry.auction < entry.sell and "-" or "") .. amount .. "|r")
      end
      end
      local quest = entry.quests and entry.quests[1]
      row.sell:SetShown(not quest)
      row.never:SetShown(not quest)
      row.quest:SetShown(quest ~= nil)
      row.progress:SetText(quest and quest.have and quest.need and quest.have .. "/" .. quest.need or "")
      row:Show()
      if not quest then shown[#shown + 1] = entry end
      keys[#keys + 1] = (quest and "quest " or "") .. entry.key .. "x" .. entry.count
    else
      row:Hide()
    end
  end
  window.offered = shown
  local key = table.concat(keys)
  if key ~= shownKey then
    shownKey = key
    settledAt = GetTime() + SETTLE
  end
  if window.armed ~= shownKey then window.armed = nil end
  window.empty:SetText(blocked and (why or "Quest log still loading, so nothing is offered yet.")
    or #shown == 0 and #held == 0 and "Nothing worth vendoring right now." or "")
  window.note:SetText(window.armed and "|cffff4040" .. (valuableShown() and "Includes soulbound, blue or better items."
      or "Click Sell again to confirm.") .. "|r"
    or "Red: vendor pays less. Auction fees not counted.")
  window.percent:SetText(db.minTotal > 0
    and "Up to " .. db.percent .. "% over vendor, or under " .. Coins(db.minTotal) .. " total"
    or "Auction up to " .. db.percent .. "% above vendor")
  window.more:SetText(#list > db.rows and (#list - db.rows) .. " more after these" or "")
  window.sellAll:SetText(window.armed and "Click again to sell" or "Sell these " .. #shown)
  window.sellAll:SetShown(#shown > 0)
  window.scan:SetText(describeScan())
  for key, head in pairs(window.heads) do
    head.arrow:SetShown(db.sortKey == key)
    if db.sortKey == key then head.arrow:SetTexCoord(0, 0.5625, db.sortDesc and 0 or 1, db.sortDesc and 1 or 0) end
  end
end

local function makeWindow()
  window = CreateFrame("Frame", "VendorCheckFrame", UIParent, "BasicFrameTemplateWithInset")
  window:Hide()
  window:SetSize(616, 111 + db.rows * 23)
  window:SetFrameStrata("HIGH")
  window:SetClampedToScreen(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)

  local title = text(window, "GameFontNormal", "CENTER")
  title:SetPoint("TOP", 0, -5)
  title:SetText("VendorCheck")
  local item = text(window, "GameFontNormalSmall", "LEFT", 170)
  item:SetPoint("TOPLEFT", 32, -30)
  item:SetText("Item")
  window.heads = {}
  -- Clicking a number column sorts by it: biggest first, then smallest first, then as before.
  for _, column in ipairs({ { "Qty", 244, 32, "count" }, { "Auction total", 280, 92, "auction" },
    { "Vendor total", 376, 92, "sell" }, { "Gap", 472, 48, "gap" } }) do
    local head = CreateFrame("Button", nil, window)
    head:SetSize(column[3], 14)
    head:SetPoint("TOPLEFT", column[2], -30)
    head.label = text(head, "GameFontNormalSmall", "RIGHT", column[3])
    head.label:SetPoint("RIGHT", 0, 0)
    head.label:SetText(column[1])
    head.arrow = head:CreateTexture(nil, "OVERLAY")
    head.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
    head.arrow:SetSize(9, 8)
    head.arrow:SetPoint("RIGHT", head, "RIGHT", -((head.label:GetStringWidth() or 0) + 3), 0)
    head.arrow:Hide()
    head:SetScript("OnClick", function() sortBy(column[4]) end)
    head:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText("Sort by " .. column[1]:lower())
      GameTooltip:AddLine("Click again to reverse it, once more for the usual order.", 1, 1, 1, true)
      GameTooltip:AddLine("Soulbound and green rows stay on top.", 0.8, 0.8, 0.8, true)
      GameTooltip:Show()
    end)
    head:SetScript("OnLeave", hideTooltip)
    window.heads[column[4]] = head
  end

  -- How old the auction prices are, top right beside the close button.
  local age = CreateFrame("Frame", nil, window)
  age:SetSize(170, 14)
  age:SetPoint("TOPRIGHT", -30, -6)
  age:EnableMouse(true)
  window.scan = text(age, "GameFontDisableSmall", "RIGHT", 170)
  window.scan:SetPoint("RIGHT", 0, 0)
  age:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Auction prices")
    GameTooltip:AddLine("From Auctionator's last full scan. Items not seen at auction for over "
      .. MAX_AGE .. " days are never listed.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  age:SetScript("OnLeave", hideTooltip)

  window.rows = {} -- made as needed by refresh
  window.empty = text(window, "GameFontDisable", "CENTER")
  window.empty:SetPoint("CENTER", 0, 10)

  local function step(amount)
    db.percent = math.max(0, math.min(200, db.percent + amount))
    refresh()
  end
  local less = button(window, "-", 24, function() step(-10) end)
  less:SetPoint("BOTTOMLEFT", 10, 36)
  local more = button(window, "+", 24, function() step(10) end)
  more:SetPoint("BOTTOMLEFT", 36, 36)
  window.percent = text(window, "GameFontHighlightSmall", "LEFT", 264)
  window.percent:SetPoint("BOTTOMLEFT", 68, 42)
  window.more = text(window, "GameFontDisableSmall", "RIGHT", 140)
  window.more:SetPoint("BOTTOMRIGHT", -138, 42)
  window.sellAll = button(window, "Sell these", 130, sellShown)
  window.sellAll:SetPoint("BOTTOMRIGHT", -10, 36)

  window.note = text(window, "GameFontDisableSmall", "LEFT", 300)
  window.note:SetPoint("BOTTOMLEFT", 12, 14)
  local never = button(window, "Don't show again", 130, function()
    setMode("off")
    window:Hide()
    say("Turned off. Type /vcheck, or change it in " .. WHERE .. ".")
  end)
  never:SetPoint("BOTTOMRIGHT", -10, 8)
  local settings = button(window, "Options", 80, function() openOptions() end)
  settings:SetPoint("BOTTOMRIGHT", -146, 8)
  window.CloseButton:SetScript("OnClick", function()
    dismissed = true
    window:Hide()
  end)
end

function open(evenIfEmpty)
  if not merchantOpen or db.mode == "off" or dismissed then return end
  if not evenIfEmpty and db.mode ~= "always" then
    local list, _, why = candidates()
    -- A reason means the player can fix it, so the window opens to say so.
    if #list == 0 and not why then return end
  end
  if not window then makeWindow() end
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", MerchantFrame, "BOTTOMLEFT", 0, -34)
  window:Show()
  shownKey, window.armed = "", nil
  refresh()
end

-- Forever names are a first name and a surname, and UnitName gives the surname where
-- other clients give the realm. First names are shared, so a key needs both.
local function fullName()
  local first, surname = UnitName("player")
  if type(surname) == "string" and surname ~= "" and not first:find(" ", 1, true) then
    return first .. " " .. surname, first
  end
  return first, first
end

-- A character's key as shown to the player: the realm only when it differs.
local function charName(key)
  local name, realm = key:match("^(.-)%-(.*)$")
  if not name then return key end
  return realm == GetRealmName() and name or name .. " (" .. realm .. ")"
end

local function copied(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for key, item in pairs(value) do out[key] = copied(item) end
  return out
end

-- Saved values come from a file anyone can edit, so each is checked before use.
local function checked(settings)
  local function number(value, fallback)
    return type(value) == "number" and value == value and value or fallback
  end
  settings.percent = math.max(0, math.min(200, number(settings.percent, 40)))
  if type(settings.never) ~= "table" then settings.never = {} end
  settings.rows = math.max(MIN_ROWS, math.min(MAX_ROWS, math.floor(number(settings.rows, DEFAULT_ROWS))))
  settings.minTotal = math.max(0, number(settings.minTotal, DEFAULT_MINIMUM))
  settings.near = math.max(NEAR_MIN, math.min(NEAR_MAX, number(settings.near, DEFAULT_NEAR)))
  -- Up to 1.7 this was a single on/off switch.
  if not MODES[settings.mode] then settings.mode = settings.hidden == true and "off" or "auto" end
  settings.hidden = settings.mode == "off"
  if settings.confirm ~= "valuable" then settings.confirm = "always" end
  -- Only known keys that are ticked are kept.
  local saved = type(settings.skip) == "table" and settings.skip or {}
  settings.skip = {}
  for key, ticked in pairs(saved) do
    if SPECS[key] and ticked == true then settings.skip[key] = true end
  end
  settings.listTools = nil
  if not SORTS[settings.sortKey] then settings.sortKey = nil end
  settings.sortDesc = settings.sortKey ~= nil and settings.sortDesc == true
  return settings
end

-- Other characters with settings saved, in name order.
local function otherCharacters()
  local keys = {}
  for key, settings in pairs(account.chars) do
    if key ~= me and type(settings) == "table" then keys[#keys + 1] = key end
  end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  return keys
end

-- Replaces this character's settings and ignored list with a copy of another's.
local function copyFrom(key)
  local source = account.chars[key]
  if type(source) ~= "table" then return end
  stopSelling()
  db = checked(copied(source))
  account.chars[me] = db
  say("Copied settings from " .. charName(key) .. ".")
end

-- Ignored items in the order of the Never list kinds, then by name.
local function ignoredItems()
  local items = {}
  for id, name in pairs(db.never) do
    local order, heading = groupOf(id)
    items[#items + 1] = { id = id, name = tostring(name), order = order, heading = heading }
  end
  table.sort(items, function(a, b)
    if a.order ~= b.order then return a.order < b.order end
    if a.name ~= b.name then return a.name < b.name end
    return tostring(a.id) < tostring(b.id)
  end)
  return items
end

-- Says whether the window would open now, so staying hidden never looks broken.
local function status()
  if db.mode == "off" then return "Off. It won't open at vendors." end
  local list, blocked, why = candidates()
  if blocked then return "On. " .. (why or "Waiting for your quest log to load.") end
  if db.mode == "always" then
    return "Always opens at vendors. " .. (#list == 0 and "Nothing in your bags qualifies right now."
      or #list .. " item(s) qualify right now.")
  end
  if #list == 0 then return "On. Nothing in your bags qualifies, so it stays hidden at vendors." end
  return "On. " .. #list .. " item(s) qualify, so it opens at vendors."
end

local function hasBuddy()
  local api = type(DisenchantBuddy) == "table" and DisenchantBuddy.API
  api = type(api) == "table" and api.v1
  return type(api) == "table" and type(api.GetDisenchantResults) == "function"
end

function refreshOptions()
  if not options then return end
  options.status:SetText(status())
  options.title:SetText("VendorCheck: " .. charName(me))
  local others = #otherCharacters() > 0
  options.sourceLabel:SetShown(others)
  options.source:SetShown(others)
  options.source:GenerateMenu()
  options.copy:SetShown(others and options.chosen ~= nil)
  options.copyArmed = false
  options.copy:SetText("Copy")
  options.mode:GenerateMenu()
  options.confirm:GenerateMenu()
  options.near:SetText("Disenchant icon: from " .. db.near .. "% of the vendor price")
  options.nearHint:SetText(hasBuddy()
    and "Lit when disenchanting is worth more than the vendor price, dim when it is close."
    or "Disenchant Buddy isn't installed, so the icon shows on every item that can be disenchanted.")
  options.rowCount:SetText("Rows shown: " .. db.rows)
  options.minimum:SetText(db.minTotal > 0
    and "Minimum auction value: " .. Coins(db.minTotal) or "Minimum auction value: off")
  local items = ignoredItems()
  local height, column, group, headings = 0, 0, nil, 0
  for index, item in ipairs(items) do
    if item.heading ~= group then
      group, headings = item.heading, headings + 1
      if column == 1 then height, column = height + 24, 0 end
      local title = options.headings[headings]
      if not title then
        title = text(options.list, "GameFontNormalSmall", "LEFT", 560)
        options.headings[headings] = title
      end
      title:SetPoint("TOPLEFT", 2, -height - 5)
      title:SetText(group)
      title:Show()
      height = height + 20
    end
    local row = options.rows[index]
    if not row then
      row = CreateFrame("Frame", nil, options.list)
      row:SetSize(290, 24)
      row.icon = row:CreateTexture(nil, "ARTWORK")
      row.icon:SetSize(18, 18)
      row.icon:SetPoint("LEFT", 2, 0)
      row.name = text(row, "GameFontHighlight", "LEFT", 184)
      row.name:SetPoint("LEFT", 26, 0)
      row.remove = button(row, "Remove", 70, function()
        db.never[row.id] = nil
        refreshOptions()
        refresh()
      end)
      row.remove:SetPoint("LEFT", 214, 0)
      options.rows[index] = row
    end
    row:SetPoint("TOPLEFT", column * 295, -height)
    row.id = item.id
    row.icon:SetTexture(ItemIcon(item.id))
    row.name:SetText(item.name)
    row:Show()
    if column == 1 then height = height + 24 end
    column = 1 - column
  end
  if column == 1 then height = height + 24 end
  for index = #items + 1, #options.rows do options.rows[index]:Hide() end
  for index = headings + 1, #options.headings do options.headings[index]:Hide() end
  options.list:SetHeight(math.max(1, height))
  options.empty:SetText(#items == 0 and "Nothing is ignored." or "")
  options.armed = false
  options.reset:SetText("Reset list")
  options.reset:SetShown(#items > 0)
end

-- A changed setting shows at once, opening the window if something now qualifies.
function changed()
  if window and window:IsShown() then refresh() else open() end
  refreshOptions()
end

local function chooseMode(mode)
  setMode(mode)
  if mode == "off" then
    if window then window:Hide() end
  else
    dismissed = false
    if window and window:IsShown() then refresh() else open() end
  end
  refreshOptions()
  say(status())
end

local function stepNear(step)
  db.near = math.max(NEAR_MIN, math.min(NEAR_MAX, db.near + step * 10))
  changed()
end

local function stepRows(step)
  db.rows = math.max(MIN_ROWS, math.min(MAX_ROWS, db.rows + step))
  changed()
end

local function stepMinimum(step)
  local chosen = step > 0 and db.minTotal or 0
  for _, value in ipairs(MINIMUMS) do
    if step > 0 and value > db.minTotal then
      chosen = value
      break
    elseif step < 0 and value < db.minTotal then
      chosen = value
    end
  end
  db.minTotal = chosen
  changed()
end

local function ignoreFromCursor()
  local kind, id, link = GetCursorInfo()
  if kind ~= "item" or not id then return end
  db.never[id] = ItemInfo(link or id) or link or ("Item " .. id)
  ClearCursor() -- puts the item back where it came from
  refreshOptions()
  refresh()
end

-- A second options page: every kind with a tick box, opened out to its subcategories.
local function makeNeverPage()
  if not Settings.RegisterCanvasLayoutSubcategory then return end
  neverPage = CreateFrame("Frame", "VendorCheckNever")
  neverPage:Hide()
  local title = text(neverPage, "GameFontNormalLarge", "LEFT")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Never list for " .. charName(me))
  local hint = text(neverPage, "GameFontHighlightSmall", "LEFT", 560)
  hint:SetPoint("TOPLEFT", 16, -40)
  hint:SetText("Ticked kinds are never listed or sold by VendorCheck. Press + to choose within one.")
  local scroll = CreateFrame("ScrollFrame", nil, neverPage, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 16, -62)
  scroll:SetPoint("BOTTOMRIGHT", -30, 12)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(600, 1)
  scroll:SetScrollChild(content)

  local lines, expanded = {}, {}
  local COLUMN = 300
  local function line(spec, parent, column)
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(COLUMN - 8, 24)
    row.spec, row.parent, row.column = spec, parent, column
    if spec.subs then
      row.expand = CreateFrame("Button", nil, row)
      row.expand:SetSize(16, 16)
      row.expand:SetPoint("LEFT", 0, 0)
      row.expand:SetScript("OnClick", function()
        expanded[spec.key] = not expanded[spec.key]
        refreshNever()
      end)
    end
    local indent = parent and 44 or 20
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(24, 24)
    row.check:SetPoint("LEFT", indent, 0)
    row.check:SetScript("OnClick", function(self)
      db.skip[spec.key] = self:GetChecked() and true or nil
      if window and window:IsShown() then refresh() else open() end
      refreshNever()
    end)
    row.label = text(row, parent and "GameFontHighlight" or "GameFontNormal", "LEFT", COLUMN - indent - 36)
    row.label:SetPoint("LEFT", indent + 28, 0)
    lines[#lines + 1] = row
  end
  -- The first five kinds on the left, the rest on the right.
  for index, kind in ipairs(KINDS) do
    local column = index <= 5 and 1 or 2
    line(kind, nil, column)
    for _, child in ipairs(kind.subs or {}) do line(child, kind, column) end
  end
  neverPage.lines = lines

  function refreshNever()
    title:SetText("Never list for " .. charName(me))
    local shown = { 0, 0 }
    for _, row in ipairs(lines) do
      local spec, parent = row.spec, row.parent
      local covered = parent and db.skip[parent.key] == true
      row.check:SetChecked(covered or db.skip[spec.key] == true)
      row.check:SetEnabled(not covered) -- the whole kind is already ticked
      local label = spec.name
      if spec.subs then
        row.expand:SetNormalTexture(expanded[spec.key] and "Interface\\Buttons\\UI-MinusButton-Up"
          or "Interface\\Buttons\\UI-PlusButton-Up")
        local ticked = 0
        for _, child in ipairs(spec.subs) do
          if db.skip[child.key] then ticked = ticked + 1 end
        end
        -- Says what is ticked inside, so a closed group never hides it.
        if ticked > 0 and not db.skip[spec.key] then label = label .. " (" .. ticked .. " ticked inside)" end
      end
      row.label:SetText(label)
      if not parent or expanded[parent.key] then
        row:SetPoint("TOPLEFT", (row.column - 1) * COLUMN, -shown[row.column] * 24)
        row:Show()
        shown[row.column] = shown[row.column] + 1
      else
        row:Hide()
      end
    end
    content:SetHeight(math.max(shown[1], shown[2]) * 24)
  end
  neverPage:SetScript("OnShow", refreshNever)

  local child = Settings.RegisterCanvasLayoutSubcategory(category, neverPage, "Never list")
end

local function makeOptions()
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  options = CreateFrame("Frame", "VendorCheckOptions")
  options:Hide()
  local title = text(options, "GameFontNormalLarge", "LEFT")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("VendorCheck: " .. charName(me))
  options.title = title

  -- The game's own drop-down, with its label to the left.
  local function dropdown(y, caption, choices, current, choose)
    local label = text(options, "GameFontHighlight", "LEFT")
    label:SetPoint("TOPLEFT", 16, y - 4)
    label:SetText(caption)
    local box = CreateFrame("DropdownButton", nil, options, "WowStyle1DropdownTemplate")
    box:SetWidth(270)
    box:SetPoint("TOPLEFT", 176, y)
    box:SetupMenu(function(_, root)
      for _, choice in ipairs(choices) do
        root:CreateRadio(choice[2], function() return current() == choice[1] end,
          function() choose(choice[1]) return MenuResponse and MenuResponse.CloseAll end, choice[1])
      end
    end)
    return box
  end
  -- Copying takes a choice and then two clicks, as it overwrites this character.
  -- It has its own row, which leaves the title room for a full name.
  options.sourceLabel = text(options, "GameFontHighlight", "LEFT")
  options.sourceLabel:SetPoint("TOPLEFT", 16, -48)
  options.sourceLabel:SetText("Copy settings from:")
  options.source = CreateFrame("DropdownButton", nil, options, "WowStyle1DropdownTemplate")
  options.source:SetWidth(270)
  options.source:SetPoint("TOPLEFT", 176, -44)
  options.source:SetDefaultText("Choose a character...")
  options.source:SetupMenu(function(_, root)
    for _, key in ipairs(otherCharacters()) do
      root:CreateRadio(charName(key), function() return options.chosen == key end, function()
        options.chosen = key
        refreshOptions()
        return MenuResponse and MenuResponse.CloseAll
      end, key)
    end
  end)
  options.copy = button(options, "Copy", 150, function()
    if not options.chosen then return end
    if not options.copyArmed then
      options.copyArmed = true
      options.copy:SetText("Click again to copy")
      return
    end
    local key = options.chosen
    options.chosen = nil
    copyFrom(key)
    changed()
  end)
  options.copy:SetPoint("TOPLEFT", 456, -46)

  options.mode = dropdown(-72, "Open at vendors:", {
    { "always", "Always" },
    { "auto", "Only when there is something to list" },
    { "off", "Off" } }, function() return db.mode end, chooseMode)

  options.status = text(options, "GameFontHighlightSmall", "LEFT", 560)
  options.status:SetPoint("TOPLEFT", 20, -104)

  -- A value with - and + buttons to its left; returns the value's label.
  local function setting(y, step)
    local less = button(options, "-", 24, function() step(-1) end)
    less:SetPoint("TOPLEFT", 16, y)
    local more = button(options, "+", 24, function() step(1) end)
    more:SetPoint("TOPLEFT", 42, y)
    local value = text(options, "GameFontHighlight", "LEFT", 500)
    value:SetPoint("TOPLEFT", 74, y - 5)
    return value
  end
  options.rowCount = setting(-124, stepRows)
  options.minimum = setting(-152, stepMinimum)
  local hint = text(options, "GameFontHighlightSmall", "LEFT", 560)
  hint:SetPoint("TOPLEFT", 20, -180)
  hint:SetText("If all you hold of an item would fetch less than this at auction, it is listed to vendor.")
  options.near = setting(-204, stepNear)
  options.nearHint = text(options, "GameFontHighlightSmall", "LEFT", 560)
  options.nearHint:SetPoint("TOPLEFT", 20, -232)
  options.confirm = dropdown(-254, "Confirm Sell these:", {
    { "always", "Always" },
    { "valuable", "Only for soulbound or blue and up" } },
    function() return db.confirm end, function(value) db.confirm = value refreshOptions() end)
  local kindsHint = text(options, "GameFontHighlightSmall", "LEFT", 560)
  kindsHint:SetPoint("TOPLEFT", 20, -292)
  kindsHint:SetText("To never list whole kinds of item, open Never list under VendorCheck on the left.")

  local heading = text(options, "GameFontNormal", "LEFT")
  heading:SetPoint("TOPLEFT", 16, -316)
  heading:SetText("Ignored items (never listed or sold by VendorCheck)")
  local drop = button(options, "Drag an item here to ignore it", 360, ignoreFromCursor)
  drop:SetHeight(26)
  drop:SetPoint("TOPLEFT", 16, -336)
  drop:SetScript("OnReceiveDrag", ignoreFromCursor)

  local scroll = CreateFrame("ScrollFrame", nil, options, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 16, -368)
  scroll:SetPoint("BOTTOMRIGHT", -30, 12) -- takes whatever height the page has
  options.list = CreateFrame("Frame", nil, scroll)
  options.list:SetSize(590, 1)
  scroll:SetScrollChild(options.list)
  options.rows, options.headings = {}, {}
  options.empty = text(options, "GameFontDisable", "LEFT")
  options.empty:SetPoint("TOPLEFT", 20, -374)

  -- Two clicks, so the whole list isn't lost by accident.
  options.reset = button(options, "Reset list", 160, function()
    if not options.armed then
      options.armed = true
      options.reset:SetText("Click again to reset")
      return
    end
    db.never = {}
    refreshOptions()
    refresh()
  end)
  options.reset:SetPoint("TOPLEFT", 386, -338)
  options:SetScript("OnShow", refreshOptions)

  category = Settings.RegisterCanvasLayoutCategory(options, "VendorCheck")
  Settings.RegisterAddOnCategory(category)
  makeNeverPage()
end

function openOptions()
  if InCombatLockdown() then
    say("Options can't open during combat.")
  elseif category and Settings.OpenToCategory then
    Settings.OpenToCategory(category:GetID())
  else
    say("This client has no add-on options window.")
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    VendorCheckDB = VendorCheckDB or {}
    if type(VendorCheckDB.chars) ~= "table" then VendorCheckDB.chars = {} end
    local name, first = fullName()
    account, me = VendorCheckDB, name .. "-" .. GetRealmName()
    -- 1.13.0 keyed by the first name alone. Those settings are set aside rather than
    -- dropped, so every character that shared them gets its own copy.
    local was = first .. "-" .. GetRealmName()
    if type(account.retired) ~= "table" then account.retired = {} end
    if was ~= me and type(account.chars[was]) == "table" then
      account.retired[was], account.chars[was] = account.chars[was], nil
    end
    if type(account.chars[me]) ~= "table" and type(account.retired[was]) == "table" then
      account.chars[me] = copied(account.retired[was])
    end
    if type(account.chars[me]) ~= "table" then
      -- Settings from before 1.13 sit loose in the account table; each character
      -- starts from a copy of them, and they are left as they were.
      local start = {}
      for key, value in pairs(VendorCheckDB) do
        if key ~= "chars" and key ~= "retired" then start[key] = copied(value) end
      end
      VendorCheckDB.chars[me] = start
    end
    db = checked(VendorCheckDB.chars[me])
    makeOptions()
  elseif event == "MERCHANT_SHOW" then
    merchantOpen, dismissed = true, false
    self:RegisterEvent("BAG_UPDATE_DELAYED") -- only listened to at a vendor
    self:RegisterEvent("QUEST_LOG_UPDATE")
    open()
  elseif event == "MERCHANT_CLOSED" then
    merchantOpen = false
    if window then window.armed = nil end
    self:UnregisterEvent("BAG_UPDATE_DELAYED")
    self:UnregisterEvent("QUEST_LOG_UPDATE")
    stopSelling()
    if window then window:Hide() end
  elseif (event == "BAG_UPDATE_DELAYED" or event == "QUEST_LOG_UPDATE") and not ticker then
    if window and window:IsShown() then refresh() else open() end
  end
end)

SLASH_VENDORCHECK1 = "/vcheck"
SlashCmdList["VENDORCHECK"] = function(message)
  message = (message or ""):lower()
  if message:match("opt") then
    openOptions()
    return
  end
  if message:match("off") then
    setMode("off")
    if window then window:Hide() end
    say("Turned off.")
    return
  end
  if message:match("reset") then
    db.never = {}
    say("Hidden items will be offered again.")
  end
  if db.mode == "off" then setMode("auto") end
  dismissed = false
  if merchantOpen then open(true) end
  say(status())
end
