-- hl.bind with a mandatory description, remembered so the shell's keybindings panel
-- can list every binding and run one when you click it (hyprctl eval run_keybinding(...)).
-- keybindings.lua and your personal/keybindings.lua both go through it.

local binds = {}

local actions = {}
-- Which descriptions each key combination holds, to forget them when it's unbound
local descriptionsByKeys = {}

-- Global, since that's what hyprctl eval can reach
function run_keybinding(description)
  local action = actions[description]
  assert(action ~= nil, "unknown keybinding: " .. description)

  if type(action) == "function" then
    action()
  else
    hl.dispatch(action)
  end
end

-- Like hl.bind, but a description is mandatory: it's what the panel shows
function binds.bind(keys, dispatcher, description, opts)
  assert(type(description) == "string" and description ~= "", "keybinding description is required")
  actions[description] = dispatcher
  descriptionsByKeys[keys] = descriptionsByKeys[keys] or {}
  table.insert(descriptionsByKeys[keys], description)
  opts = opts or {}
  opts.description = description
  return hl.bind(keys, dispatcher, opts)
end

-- Whether another key combination still runs this description (Super+period and
-- Super+semicolon both open the emoji selector)
local function stillBound(description)
  for _, descriptions in pairs(descriptionsByKeys) do
    for _, held in ipairs(descriptions) do
      if held == description then
        return true
      end
    end
  end
  return false
end

-- Frees a key combination, written the same way it was bound ("SUPER + P")
function binds.unbind(keys)
  hl.unbind(keys)
  local freed = descriptionsByKeys[keys] or {}
  descriptionsByKeys[keys] = nil
  for _, description in ipairs(freed) do
    if not stillBound(description) then
      actions[description] = nil
    end
  end
end

-- Gives a key combination a new action, instead of stacking a second one on it
function binds.rebind(keys, dispatcher, description, opts)
  binds.unbind(keys)
  return binds.bind(keys, dispatcher, description, opts)
end

return binds
