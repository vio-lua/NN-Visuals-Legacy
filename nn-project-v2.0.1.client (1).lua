--[[
================================================================================
 NN-Project (No Name Project) - клиентский косметический фреймворк для Roblox
 Build 2.0.1 | Opus
================================================================================
 ТИП СКРИПТА : LocalScript (или клиентский скрипт инжектора)
 Всё работает ТОЛЬКО на клиенте: никаких RemoteEvent, геймплей не затрагивается.
 Интерфейс создаётся в PlayerGui.

 ЧТО НОВОГО В 1.1 F1:
   * Предупреждение -> отсчёт 6 сек -> интро NN Project -> уведомление "Загрузка"
   * Меню уменьшено, кнопка открытия убрана: меню открывается кликом по ватермарке
   * Таргет-эффект при наведении на игрока (аура + панель HP/ник/Display Name)
   * Орбитальная аура, светящаяся шляпа, волны при ходьбе, снег, светлячки
   * Плащ (один блок) ИЛИ крылья (Neon/Forcefield) - выбираются через "[Выбор]"
   * Туман, цветокоррекция, время суток, FOV
   * Эффект смерти (частицы + молния) для себя и других игроков
   * Звуки интерфейса, 7 стилей интерфейса, раздел "О скрипте"
 УПРАВЛЕНИЕ: клик по ватермарке "NN-Hub" или RightShift / Insert.
================================================================================
]]

-- ============================================================================
-- 0. СЕРВИСЫ И ЗАЩИТА ОТ ПОВТОРНОГО ЗАПУСКА
-- ============================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if _G.NNProject and type(_G.NNProject.Unload) == "function" then
	pcall(_G.NNProject.Unload)
end

-- ============================================================================
-- 0.1 ВЫБОР ЯЗЫКА И ОКНО ПОДТВЕРЖДЕНИЯ (выполняется до сборки интерфейса)
-- Язык выбирается один раз и после "Continue / Продолжить" уже не меняется:
-- для смены языка скрипт нужно перезапустить.
-- Подпись кнопки языка всегда на ДРУГОМ языке: при ENG - "Выбери язык", при RUS - "Select Language".
-- ============================================================================
local SHOW_WARNING = true

local function RunLanguageAndWarning()
	local lang = "ENG"
	pcall(function()
		local id = game:GetService("LocalizationService").RobloxLocaleId
		if type(id) == "string" and string.sub(id, 1, 2) == "ru" then
			lang = "RUS" -- язык по умолчанию определяется по локали Roblox
		end
	end)
	if not SHOW_WARNING then
		return lang
	end

	local TEXT = {
		ENG = {
			heading = "⛔ WARNING",
			title = "READ THIS",
			body = "This script is only a ClientSide visual: it is not an exploit and not a fly/ESP/Aim script. Its only purpose is to decorate your gameplay.\n\nBy launching it, you confirm that you take full responsibility for your account and for any ban.",
			agree = "I agree",
			go = "Continue",
			pick = "Выбери язык:",
		},
		RUS = {
			heading = "⛔ ВНИМАНИЕ",
			title = "ПРОЧИТАЙТЕ",
			body = "Скрипт является всего лишь ClientSide-визуалом: он не является эксплойтом, а также fly/ESP/Aim-скриптом. Цель скрипта - всего лишь украсить ваш игровой процесс.\n\nПосле запуска вы подтверждаете, что берёте на себя ответственность за ваш аккаунт и его блокировку.",
			agree = "Подтверждаю",
			go = "Продолжить",
			pick = "Select Language:",
		},
	}

	local BG, PANEL, IND = Color3.fromRGB(27, 24, 29), Color3.fromRGB(35, 32, 38), Color3.fromRGB(85, 80, 90)
	local STROKE, ON, MUTED = Color3.fromRGB(52, 48, 58), Color3.fromRGB(125, 95, 215), Color3.fromRGB(140, 138, 148)
	local ERRC, WHITE = Color3.fromRGB(235, 84, 96), Color3.fromRGB(255, 255, 255)

	local function mk(class, props, children)
		local inst = Instance.new(class)
		local parent
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
			else
				inst[k] = v
			end
		end
		for _, child in ipairs(children or {}) do
			child.Parent = inst
		end
		inst.Parent = parent
		return inst
	end
	local function round(inst, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = radius
		c.Parent = inst
		return inst
	end
	local function tw(inst, info, goal)
		local t = game:GetService("TweenService"):Create(inst, info, goal)
		t:Play()
		return t
	end
	local fast = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local quint = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local quintIn = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	local back = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local slow = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

	local old = PlayerGui:FindFirstChild("NNProject_Boot")
	if old then
		old:Destroy()
	end
	local gui = mk("ScreenGui", {
		Name = "NNProject_Boot", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
	})
	local dim = mk("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Active = true, Parent = gui,
	})

	-- масштаб окна: на телефоне дополнительно 80%
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local mobile = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled
	local scale = math.clamp(math.min(vp.X / 440, vp.Y / 362), 0.5, 1.2) * (mobile and 0.8 or 1)
	local holder = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1, Parent = dim,
	})
	local uiscale = Instance.new("UIScale")
	uiscale.Scale = scale
	uiscale.Parent = holder

	local win = mk("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 24), Size = UDim2.fromOffset(400, 322),
		BackgroundColor3 = BG, BorderSizePixel = 0, GroupTransparency = 1, Parent = holder,
	})
	round(win, UDim.new(0, 18))
	mk("UIStroke", { Color = STROKE, Thickness = 1, Transparency = 0.3, Parent = win })

	local heading = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 14), Size = UDim2.fromOffset(240, 20),
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = ERRC, TextXAlignment = Enum.TextXAlignment.Left,
		Text = "", Parent = win,
	})
	local title = mk("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44),
		Size = UDim2.fromOffset(300, 28), Font = Enum.Font.GothamBold, TextSize = 21, TextColor3 = WHITE, Text = "", Parent = win,
	})
	local body = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 80), Size = UDim2.new(1, -44, 0, 132),
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", Parent = win,
	})

	-- переключатель языка: подпись + ENG / RUS
	local pickLabel = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 220), Size = UDim2.fromOffset(200, 26),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
		Text = "", Parent = win,
	})
	local segment = round(mk("Frame", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 220), Size = UDim2.fromOffset(122, 26),
		BackgroundColor3 = PANEL, BorderSizePixel = 0, Parent = win,
	}), UDim.new(1, 0))
	local langButtons = {}
	for i, code in ipairs({ "ENG", "RUS" }) do
		langButtons[code] = round(mk("TextButton", {
			Position = UDim2.fromOffset(3 + (i - 1) * 58, 3), Size = UDim2.fromOffset(56, 20), BorderSizePixel = 0,
			AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = MUTED,
			BackgroundColor3 = ON, BackgroundTransparency = 1, Text = code, Parent = segment,
		}), UDim.new(1, 0))
	end

	-- галочка "Подтверждаю / I agree" (круг с нарисованной галочкой) и кнопка продолжения
	local check = mk("TextButton", {
		BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(20, 266), Size = UDim2.fromOffset(190, 34), Parent = win,
	})
	local circle = round(mk("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = PANEL, BorderSizePixel = 0, Parent = check,
	}), UDim.new(1, 0))
	local circleStroke = mk("UIStroke", { Color = IND, Thickness = 2, Parent = circle })
	local checkFill = round(mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0),
		BackgroundColor3 = ON, BorderSizePixel = 0, Parent = circle,
	}), UDim.new(1, 0))
	local arms = {}
	for _, def in ipairs({ { 7.5, 14.5, 8, -45 }, { 14.5, 12, 15, 42 } }) do
		arms[#arms + 1] = round(mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(def[1], def[2] - 1), Size = UDim2.fromOffset(3, def[3]),
			Rotation = def[4], BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = circle,
		}), UDim.new(1, 0))
	end
	local checkLabel = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -36, 1, 0), Font = Enum.Font.GothamMedium,
		TextSize = 14, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = check,
	})
	local continue = round(mk("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 264), Size = UDim2.fromOffset(130, 36),
		BackgroundColor3 = PANEL, AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 14,
		TextColor3 = MUTED, Text = "", Parent = win,
	}), UDim.new(1, 0))

	local confirmed, finished = false, false
	local function refreshTexts()
		local t = TEXT[lang]
		heading.Text, title.Text, body.Text = t.heading, t.title, t.body
		checkLabel.Text, continue.Text, pickLabel.Text = t.agree, t.go, t.pick
		for code, button in pairs(langButtons) do
			local selected = code == lang
			tw(button, fast, { BackgroundTransparency = selected and 0 or 1, TextColor3 = selected and WHITE or MUTED })
		end
	end
	local function paintConfirm()
		tw(checkFill, back, { Size = confirmed and UDim2.fromScale(1, 1) or UDim2.fromScale(0, 0) })
		for _, arm in ipairs(arms) do
			tw(arm, fast, { BackgroundTransparency = confirmed and 0 or 1 })
		end
		tw(circleStroke, fast, { Color = confirmed and ON or IND })
		tw(checkLabel, fast, { TextColor3 = confirmed and WHITE or MUTED })
		tw(continue, fast, { BackgroundColor3 = confirmed and ON or PANEL, TextColor3 = confirmed and WHITE or MUTED })
	end

	for code, button in pairs(langButtons) do
		button.Activated:Connect(function()
			lang = code
			refreshTexts()
		end)
	end
	check.Activated:Connect(function()
		confirmed = not confirmed
		paintConfirm()
	end)
	continue.Activated:Connect(function()
		if not confirmed then
			circleStroke.Color = ERRC
			tw(circleStroke, slow, { Color = IND })
			return
		end
		finished = true
	end)

	refreshTexts()
	tw(dim, quint, { BackgroundTransparency = 0.4 })
	tw(win, quint, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0) })
	while not finished do
		task.wait(0.05)
	end

	-- язык зафиксирован: окно закрывается
	tw(win, quintIn, { GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 20) })
	local out = tw(dim, quintIn, { BackgroundTransparency = 1 })
	out.Completed:Wait()
	gui:Destroy()
	return lang
end

local Lang = RunLanguageAndWarning() -- "ENG" или "RUS"

local EN = {
	["Зелёный"] = "Green",
	["Красный"] = "Red",
	["Серый"] = "Gray",
	["Синий"] = "Blue",
	["Фиолетовый"] = "Purple",
	["Розовый"] = "Pink",
	["Голубой"] = "Light blue",
	["Низкая"] = "Low",
	["Средняя"] = "Medium",
	["Высокая"] = "High",
	["Белый"] = "White",
	["Чёрный"] = "Black",
	["Золотой"] = "Gold",
	["Лёгкий"] = "Light",
	["Средний"] = "Medium",
	["Сильный"] = "Heavy",
	["Игровое"] = "Default",
	["Рассвет"] = "Dawn",
	["День"] = "Day",
	["Закат"] = "Sunset",
	["Ночь"] = "Night",
	["Игровой"] = "Default",
	["Выкл"] = "Off",
	["Густой"] = "Thick",
	["Кастом."] = "Custom.",
	["Нет"] = "None",
	["Кино"] = "Cinema",
	["Холодная"] = "Cold",
	["Тёплая"] = "Warm",
	["Ч/Б"] = "B/W",
	["Яркая"] = "Vivid",
	["Мрачная"] = "Gloomy",
	["Дуги"] = "Arcs",
	["Кольца"] = "Rings",
	["Дуги + кольца"] = "Arcs + rings",
	["Все"] = "All",
	["Только я"] = "Only me",
	["Только другие"] = "Only others",
	["[NN-Project] Ошибка в модуле: "] = "[NN-Project] Module error: ",
	["Неон-фиолет"] = "Neon purple",
	["Мята"] = "Mint",
	["Лайм"] = "Lime",
	["Радуга"] = "Rainbow",
	["Ошибка"] = "Error",
	["Уведомления"] = "Notifications",
	["Код ошибки: "] = "Error code: ",
	["Описание сообщения"] = "Message description",
	["Бот / Rig: "] = "Bot / Rig: ",
	["Опасный импульс погашен."] = "Dangerous impulse neutralized.",
	["Плащ"] = "Cape",
	["Экипировка"] = "Gear",
	["Не удалось %s «%s».\n%s"] = "Failed to %s «%s».\n%s",
	["включить"] = "enable",
	["выключить"] = "disable",
	["Сбой модуля"] = "Module failure",
	["Модуль «%s» успешно %s."] = "Module «%s» successfully %s.",
	["включён"] = "enabled",
	["выключен"] = "disabled",
	["Готово"] = "Done",
	["Запуск"] = "Run",
	["Не удалось выполнить действие «"] = "Failed to perform action «",
	["Сбой действия"] = "Action failed",
	["Недоступно"] = "Unavailable",
	["Не удалось применить «"] = "Failed to apply «",
	["Сбой настройки"] = "Setting failed",
	["Тестовое уведомление. Визуальные эффекты работают корректно."] = "Test notification. Visual effects are working correctly.",
	["Проверка"] = "Test",
	["Это тестовая ошибка: так выглядят сообщения о сбоях модулей."] = "This is a test error: this is how module failure messages look.",
	["файл конфига повреждён"] = "config file is corrupted",
	["Выберите нужный вам FOV, в который должны попадать конечности игрока"] = "Choose the FOV that the player's limbs must fall into",
	["ВИЗУАЛЫ"] = "VISUALS",
	["Персонаж"] = "Character",
	["Следы движения"] = "Motion trails",
	["Неоновые ленты за руками и ногами"] = "Neon ribbons behind hands and feet",
	["Аура частиц"] = "Particle aura",
	["Частицы и свечение вокруг тела"] = "Particles and glow around the body",
	["Орбитальная аура"] = "Orbital aura",
	["Шары с лентами, покачиваются при ходьбе"] = "Orbs with ribbons that bounce as you walk",
	["Светящаяся шляпа"] = "Glowing hat",
	["Конус из лучей над головой"] = "Cone of rays above the head",
	["Один блок, висит на шарнире"] = "One block on a hinge",
	["Цвет"] = "Color",
	["Цвет плаща"] = "Cape color",
	["Материал"] = "Material",
	["ЭФФЕКТЫ"] = "EFFECTS",
	["Бой"] = "Combat",
	["Тряска камеры"] = "Camera shake",
	["Реакция на получаемый урон"] = "Reacts to damage taken",
	["Смерть: молния"] = "Death: lightning",
	["Разрыв на частицы и молния"] = "Particle burst and lightning",
	["Смерть: распад"] = "Death: decay",
	["Рассыпается на частицы, без молнии"] = "Crumbles into particles, no lightning",
	["Цели смерти"] = "Death for",
	["Для кого играет"] = "Who it plays for",
	["Цель"] = "Target",
	["Таргет-эффект"] = "Target effect",
	["Аура на цели в прицеле"] = "Aura on the targeted player",
	["Инфо о цели"] = "Target info",
	["HP, ник и Display Name сверху"] = "HP, nick and Display Name on top",
	["Боты и Rig"] = "Bots and Rigs",
	["Таргет и на ботах с Humanoid"] = "Also targets Humanoid bots",
	["Зона таргета"] = "Target zone",
	["Настроить FOV прицела"] = "Set crosshair FOV",
	["Дистанция"] = "Distance",
	["Макс. дальность"] = "Max range",
	[" ст."] = " st.",
	["Стиль таргета"] = "Aura style",
	["Вид ауры"] = "Aura look",
	["МИР"] = "WORLD",
	["Погода и свет"] = "Weather & light",
	["Снег"] = "Snow",
	["Крупный снег по всей карте"] = "Big snowfall over the whole map",
	["Сила снега"] = "Snow level",
	["Плотность"] = "Density",
	["Светлячки"] = "Fireflies",
	["Мягкие огоньки вокруг игрока"] = "Soft glowing lights around you",
	["Время суток"] = "Time of day",
	["Фиксирует время"] = "Locks the time",
	["Туман"] = "Fog",
	["Пресеты и кастом"] = "Presets and custom",
	["Цвет тумана"] = "Fog color",
	["Для режима «Кастом.»"] = "For «Custom.» mode",
	["Сила тумана"] = "Fog power",
	["Поверхность"] = "Surface",
	["Следы шагов"] = "Footprints",
	["Светящиеся отпечатки на полу"] = "Glowing prints on the floor",
	["Волны при ходьбе"] = "Walk waves",
	["Круги от шагов, прыжка и падения"] = "Ripples from steps, jumps and landings",
	["Интервал волн"] = "Interval",
	["Секунды между"] = "Seconds between",
	["%.1f с"] = "%.1f s",
	["Дальность волн"] = "Range",
	["Радиус, студы"] = "Radius, studs",
	["ЭКРАН"] = "SCREEN",
	["Ватермарка"] = "Watermark",
	["Показывать FPS"] = "Show FPS",
	["Пинг"] = "Ping",
	["Показывать пинг"] = "Show ping",
	["Ник"] = "Nick",
	["Показывать ваш ник"] = "Show your nickname",
	["Тариф"] = "Plan",
	["Показывать тариф"] = "Show plan",
	["Размер"] = "Size",
	["Позиция X"] = "Position X",
	["Лево"] = "Left",
	["Центр"] = "Center",
	["Право"] = "Right",
	["Позиция Y"] = "Position Y",
	["Вверху"] = "Top",
	["Внизу"] = "Bottom",
	["Картинка"] = "Picture",
	["Свой FOV"] = "Custom FOV",
	["Включить управление FOV"] = "Enable FOV control",
	["Значение FOV"] = "FOV value",
	["Цветокоррекция"] = "Color grade",
	["Цвет тона"] = "Tint color",
	["Кино-свечение"] = "Cinematic glow",
	["Bloom и блюр на скорости"] = "Bloom and speed blur",
	["НАСТРОЙКИ"] = "SETTINGS",
	["Стиль"] = "Style",
	["Стиль меню"] = "Menu style",
	["Цвет интерфейса"] = "Interface color",
	["Цвет эффектов"] = "FX color",
	["Неон везде"] = "Neon everywhere",
	["Сила ауры"] = "Aura power",
	["Частицы и свечение"] = "Particles and glow",
	["Масштаб меню"] = "Menu scale",
	["Размер окна"] = "Window size",
	["Невозможно сменить масштаб на мобильном устройстве: доступно только 80%."] = "Cannot change the scale on a mobile device: only 80% is available.",
	["Система"] = "System",
	["Звуки"] = "Sounds",
	["Звуки интерфейса"] = "Interface sounds",
	["Ошибки видны всегда"] = "Errors are always shown",
	["Время показа"] = "Show time",
	["3 сек"] = "3 sec",
	["5 сек"] = "5 sec",
	["8 сек"] = "8 sec",
	["Размер увед."] = "Notif. size",
	["Увед.: X"] = "Notif.: X",
	["Позиция"] = "Position",
	["Так выглядят уведомления."] = "This is how notifications look.",
	["Увед.: Y"] = "Notif.: Y",
	["Защита от выброса за карту"] = "Protection from being flung off the map",
	["Тест уведомления"] = "Test notification",
	["Информационное окно"] = "Info popup",
	["Тест ошибки"] = "Test error",
	["Шаблон с кодом"] = "Template with code",
	["Тест тряски"] = "Test shake",
	["Тест молнии"] = "Test lightning",
	["Молния рядом с вами"] = "Lightning near you",
	["Тест распада"] = "Test decay",
	["Ваше тело рассыпется и вернётся"] = "Your body crumbles and returns",
	["Отключить всё"] = "Disable all",
	["Выключить визуальные модули"] = "Turn off visual modules",
	["Все визуальные модули выключены."] = "All visual modules disabled.",
	["Выгрузить скрипт"] = "Unload script",
	["Убрать NN-Project полностью"] = "Remove NN-Project completely",
	["   Назад"] = "   Back",
	["Версия "] = "Version ",
	["Разработчики"] = "Developers",
	["великий китаец DeepSeek"] = "the great Chinese DeepSeek",
	["Gemini (с деменцией)"] = "Gemini (with dementia)",
	["ВСЕ ПРАВА ЗАЩИЩЕНЫ ВЛАДЕЛЬЦЕМ vio.dev"] = "ALL RIGHTS RESERVED BY THE OWNER vio.dev",
	["О скрипте"] = "About",
	["Конфигов пока нет. Введите имя справа и нажмите «Сохранить»."] = "No configs yet. Enter a name on the right and press «Save».",
	["Да"] = "Yes",
	["Отмена"] = "Cancel",
	["Конфиги"] = "Configs",
	["Имя нового конфига"] = "New config name",
	["Сначала выберите конфиг в списке."] = "Select a config in the list first.",
	["Сохранить"] = "Save",
	["Конфиг «"] = "Config «",
	["» уже есть. Выберите его и нажмите «Переписать»."] = "» already exists. Select it and press «Overwrite».",
	["» сохранён."] = "» saved.",
	["Загрузить"] = "Load",
	["» загружен."] = "» loaded.",
	["Переписать"] = "Overwrite",
	["Переписать конфиг «"] = "Overwrite config «",
	["» текущими настройками?"] = "» with the current settings?",
	["» переписан."] = "» overwritten.",
	["Удалить"] = "Delete",
	["Удалить конфиг «"] = "Delete config «",
	["»? Это нельзя отменить."] = "»? This cannot be undone.",
	["» удалён."] = "» deleted.",
	["Файловая система недоступна: конфиги хранятся только до перезахода в игру."] = "File system unavailable: configs are kept only until you rejoin the game.",
	["Подождите, скрипт ещё загружается."] = "Please wait, the script is still loading.",
	["Загрузка"] = "Loading",
	["⛔ ВНИМАНИЕ"] = "⛔ WARNING",
	["ПРОЧИТАЙТЕ"] = "READ THIS",
	["Скрипт является всего лишь ClientSide-визуалом: он не является эксплойтом, а также fly/ESP/Aim-скриптом. Цель скрипта - всего лишь украсить ваш игровой процесс.\n\nПосле запуска вы подтверждаете, что берёте на себя ответственность за ваш аккаунт и его блокировку."] = "This script is only a ClientSide visual: it is not an exploit and not a fly/ESP/Aim script. Its only purpose is to decorate your gameplay.\n\nBy launching it, you confirm that you take full responsibility for your account and for any ban.",
	["Подтверждаю"] = "I agree",
	["Продолжить"] = "Continue",
	["Добро пожаловать в..."] = "Welcome to...",
	["Подождите"] = "Please wait",
	["Загружаем скрипт, это займет от 10 до 20 секунд. Проявите терпение пожалуйста."] = "Loading the script, this will take from 10 to 20 seconds. Please be patient.",
	["Скрипт загружен. Меню открывается кликом по ватермарке NN-Hub или клавишей RightShift."] = "Script loaded. Open the menu by clicking the NN-Hub watermark or pressing RightShift.",
	["Отключение..."] = "Disconnecting...",
	["До следующего запуска!"] = "See you next launch!",
	["Режим картошки"] = "Potato mode",
	["Убирает текстуры, только у вас"] = "Strips textures, only for you",
	["Дождь"] = "Rain",
	["Тихий быстрый дождь со звуком"] = "Quiet fast rain with sound",
	["Растяг экрана"] = "Stretch res",
	["Сжимает картинку по вертикали"] = "Squeezes the image vertically",
	["Значение"] = "Value",
	["Растяг: 0.50 - 1.00"] = "Stretch: 0.50 - 1.00",
	["Блюр"] = "Blur",
	["Сила на скорости"] = "Power at speed",
	["Свечение"] = "Glow",
	["Сила bloom"] = "Bloom power",
	["Вишня"] = "Cherry",
	["Черника"] = "Blueberry",
	["Голубика"] = "Bog bilberry",
	["Нежный красный"] = "Soft red",
	["Рой"] = "Swarm",
	["Трейл: от торса"] = "Trail: torso",
	["Плоская лента от торса"] = "Flat ribbon from torso",
	["Трейл: от ног"] = "Trail: feet",
	["Лента от ног, видна со всех сторон"] = "Feet ribbon, faces camera",
	["Длина"] = "Length",
	["Макс. длина, студы"] = "Max length, studs",
	["Время"] = "Lifetime",
	["Секунды жизни"] = "Seconds alive",
	["Ширина"] = "Width",
	["Студы"] = "Studs",
	["Орбиты"] = "Orbs",
	["Количество шаров"] = "Orb count",
	["КАМЕРА"] = "CAMERA",
	["Камера"] = "Camera",
	["Прицел"] = "Crosshair",
	["Отставание камеры"] = "Camera bounce",
	["Плавно, не от 1 лица"] = "Smooth, not in 1st person",
	["Сила"] = "Power",
	["Видно своё тело от 1 лица"] = "See your body in first person",
	["Крестик в стиле Minecraft"] = "Minecraft-style cross",
	["Рамка прицела"] = "Crosshair box",
	["Рамка на детали под прицелом"] = "Box on the part you aim at",
	["Рамка"] = "Box",
	["Альфа"] = "Alpha",
	["Прозрачность рамки"] = "Box transparency",
	["Квадрат прицела"] = "Crosshair square",
	["Квадрат парит над поверхностью"] = "Square floating above surface",
	["Квадрат"] = "Square",
	["Прозрачность квадрата"] = "Square transparency",
	["Проверка среды клиента"] = "Checking client environment",
	["Загрузка ассетов и звуков: "] = "Loading assets and sounds: ",
	["Проверяю цельность данных"] = "Verifying data integrity",
	["Успешно, загружаю скрипт"] = "Success, loading the script",
	["Всегда от 3 лица"] = "Always third person",
	["Работает в любой игре"] = "Works in any game",
	["Камера от 3 лица"] = "Third-person camera",
	["FOV этой функции"] = "FOV of this function",
}


--- Перевод строки интерфейса: в русском режиме возвращает оригинал
local function T(s)
	if Lang == "ENG" then
		return EN[s] or s
	end
	return s
end


-- ============================================================================
-- 1. КОНФИГУРАЦИЯ, СТИЛИ, ПРЕСЕТЫ
-- ============================================================================
local CONFIG = {
	ProjectName = "NN-Project",
	HubName = "NN-Hub",
	Version = "2.0.1",
	Patch = "", -- у новой версии 2.x.x F-патча пока нет
	Generation = "Opus",
	Plan = "Free",                -- поле "тариф" в ватермарке
	ToggleKeys = { Enum.KeyCode.RightShift, Enum.KeyCode.Insert },
	OpenMenuOnStart = true,
	UseDisplayName = true,
	NotifyDuration = 5,
	MaxNotifications = 5,
	LowHpThreshold = 0.30,
	TargetRange = 150,            -- дальность таргет-эффекта (студы)
	AntiFlingSpeed = 280,         -- скорость (студ/с), выше которой импульс считается флингом
	AntiFlingSpin = 80,           -- угловая скорость, выше которой импульс считается флингом
	VignetteImageId = "",
	SnowTexture = "rbxasset://textures/particles/smoke_main.dds",
	RainTexture = "rbxasset://textures/particles/smoke_main.dds",
	RainSquash = -2,              -- вытягивание капель; если капли выглядят широкими, смените знак на 2
	DeathParticleTexture = "rbxassetid://102651850556408",
	ShowWarning = SHOW_WARNING,   -- окно "ВНИМАНИЕ" с выбором языка (см. раздел 0.1)
	ShowIntro = true,
	WarningCountdown = 6,         -- отсчёт после "Продолжить"
	IntroHold = 3,                -- сколько интро стоит после завершения анимации
	MinLoadTime = 10,             -- минимальное время "Загрузки" (текст уведомления: 10-20 сек)
	MaxLoadTime = 20,
	GuiName = "NNProject_Gui",
	FxFolderName = "NNProject_ClientFX",
}
CONFIG.BuildLabel = string.format("Build %s%s | %s", CONFIG.Version, CONFIG.Patch ~= "" and (" F" .. CONFIG.Patch) or "", CONFIG.Generation)

local SOUND_IDS = {
	Notify = 104673402060812,
	Error = 107294127858629,
	On = 8037925892,
	Off = 8037926758,
	Disintegrate = 102651850556408,
	Rain = 1516791621,
	Intro = 91896029011112,
	Lightning = 120494941983036,
}

-- Стили интерфейса: те же тёмные тона, что и у фиолетового, но с другим оттенком
local UI_SKINS = {
	{ Name = T("Зелёный"), Colors = {
		Background = Color3.fromRGB(22, 28, 24), Panel = Color3.fromRGB(30, 38, 33), Indicator = Color3.fromRGB(72, 92, 78),
		Stroke = Color3.fromRGB(44, 58, 48), Accent = Color3.fromRGB(72, 170, 100), AccentSoft = Color3.fromRGB(170, 255, 200),
		SwitchOn = Color3.fromRGB(80, 190, 115), SwitchOff = Color3.fromRGB(52, 66, 57), Pill = Color3.fromRGB(38, 50, 42),
		Muted = Color3.fromRGB(136, 150, 141) } },
	{ Name = T("Красный"), Colors = {
		Background = Color3.fromRGB(29, 22, 23), Panel = Color3.fromRGB(39, 30, 31), Indicator = Color3.fromRGB(95, 72, 74),
		Stroke = Color3.fromRGB(60, 44, 46), Accent = Color3.fromRGB(190, 70, 80), AccentSoft = Color3.fromRGB(255, 175, 180),
		SwitchOn = Color3.fromRGB(215, 85, 95), SwitchOff = Color3.fromRGB(68, 52, 54), Pill = Color3.fromRGB(52, 38, 40),
		Muted = Color3.fromRGB(150, 138, 140) } },
	{ Name = T("Серый"), Colors = {
		Background = Color3.fromRGB(25, 25, 27), Panel = Color3.fromRGB(35, 35, 38), Indicator = Color3.fromRGB(85, 85, 92),
		Stroke = Color3.fromRGB(52, 52, 58), Accent = Color3.fromRGB(150, 150, 165), AccentSoft = Color3.fromRGB(215, 215, 230),
		SwitchOn = Color3.fromRGB(160, 160, 180), SwitchOff = Color3.fromRGB(62, 62, 68), Pill = Color3.fromRGB(46, 46, 52),
		Muted = Color3.fromRGB(140, 140, 148) } },
	{ Name = T("Синий"), Colors = {
		Background = Color3.fromRGB(22, 25, 31), Panel = Color3.fromRGB(30, 35, 45), Indicator = Color3.fromRGB(70, 82, 110),
		Stroke = Color3.fromRGB(44, 52, 70), Accent = Color3.fromRGB(70, 110, 200), AccentSoft = Color3.fromRGB(170, 200, 255),
		SwitchOn = Color3.fromRGB(85, 125, 225), SwitchOff = Color3.fromRGB(52, 60, 80), Pill = Color3.fromRGB(38, 45, 60),
		Muted = Color3.fromRGB(136, 142, 155) } },
	{ Name = T("Фиолетовый"), Colors = {
		Background = Color3.fromRGB(28, 22, 36), Panel = Color3.fromRGB(47, 37, 53), Indicator = Color3.fromRGB(92, 76, 104),
		Stroke = Color3.fromRGB(58, 46, 66), Accent = Color3.fromRGB(122, 86, 168), AccentSoft = Color3.fromRGB(196, 172, 232),
		SwitchOn = Color3.fromRGB(125, 95, 215), SwitchOff = Color3.fromRGB(64, 52, 72), Pill = Color3.fromRGB(54, 43, 62),
		Muted = Color3.fromRGB(168, 150, 192) } },
	{ Name = T("Розовый"), Colors = {
		Background = Color3.fromRGB(30, 23, 28), Panel = Color3.fromRGB(41, 31, 38), Indicator = Color3.fromRGB(100, 72, 90),
		Stroke = Color3.fromRGB(62, 44, 56), Accent = Color3.fromRGB(205, 85, 160), AccentSoft = Color3.fromRGB(255, 180, 225),
		SwitchOn = Color3.fromRGB(225, 100, 175), SwitchOff = Color3.fromRGB(72, 52, 64), Pill = Color3.fromRGB(54, 40, 50),
		Muted = Color3.fromRGB(152, 138, 148) } },
	{ Name = T("Голубой"), Colors = {
		Background = Color3.fromRGB(22, 28, 31), Panel = Color3.fromRGB(30, 39, 44), Indicator = Color3.fromRGB(70, 95, 105),
		Stroke = Color3.fromRGB(44, 60, 68), Accent = Color3.fromRGB(60, 170, 195), AccentSoft = Color3.fromRGB(175, 235, 255),
		SwitchOn = Color3.fromRGB(70, 185, 215), SwitchOff = Color3.fromRGB(52, 68, 76), Pill = Color3.fromRGB(38, 52, 58),
		Muted = Color3.fromRGB(136, 148, 152) } },
}

local THEME = {
	Text = Color3.fromRGB(255, 255, 255),
	Error = Color3.fromRGB(235, 84, 96),
	Knob = Color3.fromRGB(238, 236, 244),
}
for key, color in pairs(UI_SKINS[5].Colors) do
	THEME[key] = color
end

local TI = {
	Fast = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Medium = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Slow = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Expo = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
	In = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
	Back = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}

local ERR = { ENABLE = "NN-E101", DISABLE = "NN-E102", TEST = "NN-E900" }

local AURA_LEVELS = {
	{ Name = T("Низкая"), Rate = 0.6, Glow = 5.5 },
	{ Name = T("Средняя"), Rate = 1.0, Glow = 7.0 },
	{ Name = T("Высокая"), Rate = 1.8, Glow = 9.0 },
}
local UI_SCALES = { 0.8, 1.0, 1.2 }
local NOTIFY_DURATIONS = { 3, 5, 8 }
local GEAR_COLORS = {
	{ Name = T("Фиолетовый"), Color = Color3.fromRGB(150, 90, 255) },
	{ Name = T("Синий"), Color = Color3.fromRGB(60, 120, 255) },
	{ Name = T("Красный"), Color = Color3.fromRGB(255, 60, 70) },
	{ Name = T("Зелёный"), Color = Color3.fromRGB(60, 230, 120) },
	{ Name = T("Белый"), Color = Color3.fromRGB(245, 245, 255) },
	{ Name = T("Чёрный"), Color = Color3.fromRGB(22, 22, 28) },
	{ Name = T("Золотой"), Color = Color3.fromRGB(255, 195, 60) },
	{ Name = T("Розовый"), Color = Color3.fromRGB(255, 100, 200) },
}
local CAPE_MATERIALS = {
	{ Name = "Neon", Material = Enum.Material.Neon },
	{ Name = "Forcefield", Material = Enum.Material.ForceField },
	{ Name = "Glass", Material = Enum.Material.Glass },
}
local SNOW_LEVELS = {
	{ Name = T("Лёгкий"), Rate = 120 },
	{ Name = T("Средний"), Rate = 260 },
	{ Name = T("Сильный"), Rate = 480 },
}
local TIME_PRESETS = {
	{ Name = T("Игровое") },
	{ Name = T("Рассвет"), Clock = 6.2 },
	{ Name = T("День"), Clock = 14 },
	{ Name = T("Закат"), Clock = 18.3 },
	{ Name = T("Ночь"), Clock = 0 },
}
local FOG_MODES = {
	{ Name = T("Игровой") },
	{ Name = T("Выкл"), Start = 900000, End = 1000000, Density = 0, Haze = 0, Color = Color3.fromRGB(190, 186, 210) },
	{ Name = T("Лёгкий"), Start = 40, End = 900, Density = 0.22, Haze = 0.9, Color = Color3.fromRGB(176, 172, 200) },
	{ Name = T("Густой"), Start = 0, End = 260, Density = 0.5, Haze = 2.4, Color = Color3.fromRGB(150, 146, 175) },
	{ Name = T("Кастом."), Custom = true, Start = 30, End = 700, Density = 0.3, Haze = 1.2 },
}
local GRADES = {
	{ Name = T("Нет") },
	{ Name = T("Кино"), Contrast = 0.18, Saturation = 0.2, Brightness = 0.01, Tint = Color3.fromRGB(255, 246, 236) },
	{ Name = T("Холодная"), Contrast = 0.12, Saturation = 0.05, Brightness = 0, Tint = Color3.fromRGB(200, 225, 255) },
	{ Name = T("Тёплая"), Contrast = 0.1, Saturation = 0.15, Brightness = 0.02, Tint = Color3.fromRGB(255, 225, 190) },
	{ Name = T("Ч/Б"), Contrast = 0.2, Saturation = -1, Brightness = 0, Tint = Color3.fromRGB(255, 255, 255) },
	{ Name = T("Яркая"), Contrast = 0.15, Saturation = 0.5, Brightness = 0.03, Tint = Color3.fromRGB(255, 255, 255) },
	{ Name = T("Мрачная"), Contrast = 0.25, Saturation = -0.35, Brightness = -0.06, Tint = Color3.fromRGB(210, 205, 225) },
	{ Name = T("Кастом."), Custom = true, Contrast = 0.12, Saturation = 0.1, Brightness = 0 },
}
local TARGET_STYLES = { T("Дуги"), T("Кольца"), T("Дуги + кольца"), T("Рой") }
local DEATH_TARGETS = { T("Все"), T("Только я"), T("Только другие") }

-- Пользовательские настройки (индексы в списках выше)
local Settings = {
	AuraLevel = 2, UiScale = 2, NotifyDurationIndex = 2, UiSkin = 5,
	GearColor = 1, CapeMaterial = 1,
	SnowLevel = 2, Time = 1, Fog = 1, Grade = 1, TargetStyle = 3, DeathTargets = 1,
	Fov = 70, WaveInterval = 4, WaveRange = 7,
	FogColor = Color3.fromRGB(176, 172, 200), GradeTint = Color3.fromRGB(255, 240, 230),
	FogStrength = 45,
	WmScale = 100, NotifyScale = 100, WmH = 2, WmV = 1, NotifyH = 3, NotifyV = 2,
	TargetFov = 12, TargetRange = 150,
	StretchRes = 0.75, BlurPower = 45, GlowPower = 38,
	FireflyColor = Color3.fromRGB(200, 255, 120), FireflySize = 50,
	TrailLength = 25, TrailLife = 8, TrailWidth = 12, OrbitCount = 6, CamBounce = 40,
	BoxSize = 100, BoxAlpha = 45, CrosshairSize = 100,
	ThirdDistance = 10, ThirdFov = 70,
}


-- ============================================================================
-- 2. УТИЛИТЫ
-- ============================================================================
local NSK = NumberSequenceKeypoint.new
local NS = NumberSequence.new

--- Создаёт Instance, выставляет свойства, добавляет детей. Parent ставится последним.
local function Create(className, props, children)
	local inst = Instance.new(className)
	local parent = nil
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function Corner(radius)
	return Create("UICorner", { CornerRadius = radius })
end

local function Tween(inst, info, goal)
	local tw = TweenService:Create(inst, info, goal)
	tw:Play()
	return tw
end

local function Lerp(a, b, t)
	return a + (b - a) * t
end

--- Независимое от FPS экспоненциальное сглаживание: value += (target - value) * ExpAlpha(k, dt)
local function ExpAlpha(speed, dt)
	return 1 - math.exp(-speed * dt)
end

--- Maid: собирает соединения, Instance, функции и вложенные Maid и чистит всё разом.
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _items = {} }, Maid)
end

function Maid:Give(item)
	self._items[#self._items + 1] = item
	return item
end

function Maid:Clean()
	local items = self._items
	self._items = {}
	for i = #items, 1, -1 do
		local item = items[i]
		local kind = typeof(item)
		if kind == "RBXScriptConnection" then
			item:Disconnect()
		elseif kind == "Instance" then
			if item:IsA("TweenBase") then
				item:Cancel()
			end
			item:Destroy()
		elseif kind == "function" then
			pcall(item)
		elseif kind == "thread" then
			pcall(task.cancel, item)
		elseif kind == "table" then
			if type(item.Clean) == "function" then
				item:Clean()
			elseif type(item.Destroy) == "function" then
				item:Destroy()
			end
		end
	end
end
Maid.Destroy = Maid.Clean

local Root = Maid.new() -- глобальная очистка при выгрузке

-- Хелперы персонажа
local function GetHumanoid(char)
	char = char or LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function GetRoot(char)
	char = char or LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function GetCamera()
	return Workspace.CurrentCamera
end

-- Папка для всех клиентских 3D-эффектов
local OldFx = Workspace:FindFirstChild(CONFIG.FxFolderName)
if OldFx then
	OldFx:Destroy()
end
local FxFolder = Create("Folder", { Name = CONFIG.FxFolderName, Parent = Workspace })

-- Общие параметры луча (обновляются перед каждым вызовом)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

--- Raycast, игнорирующий своего персонажа и папку эффектов.
--- respectCollide = true: пропускает детали с CanCollide = false (удобно для пола).
local function Raycast(origin, direction, character, respectCollide)
	local list = { FxFolder }
	if character then
		list[2] = character
	end
	rayParams.FilterDescendantsInstances = list
	rayParams.RespectCanCollide = respectCollide == true
	return Workspace:Raycast(origin, direction, rayParams)
end

--- Привязывает билдер к персонажу: вызывается сейчас и при каждом респавне.
--- builder(char, charMaid, isAlive): charMaid чистится при смерти/респавне/выключении.
--- isAlive() нужно проверять после любых WaitForChild.
local function BindCharacter(parentMaid, builder)
	local charMaid = Maid.new()
	parentMaid:Give(charMaid)
	local generation = 0

	local function attach(char)
		generation += 1
		local mine = generation
		charMaid:Clean()
		task.spawn(function()
			local ok, err = pcall(builder, char, charMaid, function()
				return mine == generation and char.Parent ~= nil
			end)
			if not ok then
				warn(T("[NN-Project] Ошибка в модуле: ") .. tostring(err))
			end
		end)
	end

	if LocalPlayer.Character then
		attach(LocalPlayer.Character)
	end
	parentMaid:Give(LocalPlayer.CharacterAdded:Connect(attach))
	parentMaid:Give(LocalPlayer.CharacterRemoving:Connect(function()
		generation += 1
		charMaid:Clean()
	end))
	-- Поднимается первым при очистке: отменяет билдеры, которые ещё ждут WaitForChild
	parentMaid:Give(function()
		generation += 1
	end)
end


-- ============================================================================
-- 3. ПАЛИТРА НЕОНА (цвета эффектов, не зависит от стиля интерфейса)
-- ============================================================================
local Palette = {
	Index = 1,
	Changed = Instance.new("BindableEvent"),
	Schemes = {
		{ Name = T("Неон-фиолет"), A = Color3.fromRGB(150, 90, 255), B = Color3.fromRGB(235, 110, 255) },
		{ Name = T("Мята"), A = Color3.fromRGB(80, 255, 200), B = Color3.fromRGB(80, 160, 255) },
		{ Name = T("Закат"), A = Color3.fromRGB(255, 140, 80), B = Color3.fromRGB(255, 60, 150) },
		{ Name = T("Лайм"), A = Color3.fromRGB(190, 255, 70), B = Color3.fromRGB(60, 230, 140) },
		{ Name = T("Радуга"), Rainbow = true, A = Color3.fromRGB(255, 80, 80), B = Color3.fromRGB(80, 80, 255) },
	{ Name = T("Белый"), A = Color3.fromRGB(255, 255, 255), B = Color3.fromRGB(205, 215, 240) },
	{ Name = T("Вишня"), A = Color3.fromRGB(135, 22, 50), B = Color3.fromRGB(205, 55, 85) },
	{ Name = T("Черника"), A = Color3.fromRGB(28, 42, 125), B = Color3.fromRGB(70, 100, 210) },
	{ Name = T("Голубика"), A = Color3.fromRGB(130, 190, 255), B = Color3.fromRGB(195, 228, 255) },
	{ Name = T("Нежный красный"), A = Color3.fromRGB(255, 125, 125), B = Color3.fromRGB(255, 180, 175) },
	},
}

function Palette.Current()
	return Palette.Schemes[Palette.Index]
end

function Palette.IsRainbow()
	return Palette.Current().Rainbow == true
end

function Palette.GetColors()
	local scheme = Palette.Current()
	if scheme.Rainbow then
		local t = os.clock() * 0.15
		return Color3.fromHSV(t % 1, 0.75, 1), Color3.fromHSV((t + 0.3) % 1, 0.75, 1)
	end
	return scheme.A, scheme.B
end

function Palette.Sequence()
	local scheme = Palette.Current()
	if scheme.Rainbow then
		local t = os.clock() * 0.15
		local keys = {}
		for i = 0, 4 do
			keys[#keys + 1] = ColorSequenceKeypoint.new(i / 4, Color3.fromHSV((t + i * 0.2) % 1, 0.75, 1))
		end
		return ColorSequence.new(keys)
	end
	return ColorSequence.new(scheme.A, scheme.B)
end

-- ============================================================================
-- 3.1 СТИЛИ ИНТЕРФЕЙСА (Skin): привязка свойств к ключам темы + плавная смена
-- ============================================================================
local Skin = { Index = Settings.UiSkin, _bound = {}, _refreshers = {} }

function Skin.Bind(inst, prop, key)
	inst[prop] = THEME[key]
	Skin._bound[#Skin._bound + 1] = { inst, prop, key }
	return inst
end

function Skin.OnChange(fn)
	Skin._refreshers[#Skin._refreshers + 1] = fn
end

function Skin.Apply(index, instant)
	Skin.Index = index
	for key, color in pairs(UI_SKINS[index].Colors) do
		THEME[key] = color
	end
	local alive = {}
	for _, entry in ipairs(Skin._bound) do
		local inst = entry[1]
		if inst.Parent ~= nil then
			alive[#alive + 1] = entry
			if instant then
				inst[entry[2]] = THEME[entry[3]]
			else
				Tween(inst, TI.Medium, { [entry[2]] = THEME[entry[3]] })
			end
		end
	end
	Skin._bound = alive
	for _, fn in ipairs(Skin._refreshers) do
		pcall(fn)
	end
end

--- Create + автопривязка: props.Skin = { СвойствоЦвета = "КлючТемы" }
local function Make(className, props, children)
	props = props or {}
	local skinMap = props.Skin
	props.Skin = nil
	local inst = Create(className, props, children)
	if skinMap then
		for prop, key in pairs(skinMap) do
			Skin.Bind(inst, prop, key)
		end
	end
	return inst
end

local function ColorToHex(c)
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function HexToColor(text)
	text = (tostring(text):gsub("#", ""):gsub("%s", ""))
	if #text == 3 then
		text = text:gsub(".", "%0%0")
	end
	if #text ~= 6 or not text:match("^%x+$") then
		return nil
	end
	return Color3.fromRGB(tonumber(text:sub(1, 2), 16), tonumber(text:sub(3, 4), 16), tonumber(text:sub(5, 6), 16))
end

-- ============================================================================
-- 4. КОРНЕВОЙ ИНТЕРФЕЙС И РЕЕСТРЫ
-- ============================================================================
local OldGui = PlayerGui:FindFirstChild(CONFIG.GuiName)
if OldGui then
	OldGui:Destroy()
end

local ScreenGui = Create("ScreenGui", {
	Name = CONFIG.GuiName,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = PlayerGui,
})

-- Остатки эффектов Lighting от прошлого запуска
for _, child in ipairs(Lighting:GetChildren()) do
	if string.sub(child.Name, 1, 3) == "NN_" then
		child:Destroy()
	end
end

local Features = {} -- id -> { Id, Name, Section, Enabled, UI }
local Modules = {}  -- id -> { Enable, Disable, ... }

local function IsEnabled(id)
	local feature = Features[id]
	return feature ~= nil and feature.Enabled == true
end

local function RegisterFeature(id, name, section)
	Features[id] = Features[id] or { Id = id, Name = name, Section = section, Enabled = false }
	return Features[id]
end

--- Камера в первом лице: она находится практически в голове персонажа
local function IsFirstPerson()
	local cam = GetCamera()
	if not cam then
		return false
	end
	if LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
		return true
	end
	-- зум стандартной камеры: в первом лице расстояние камера - фокус около 0.5 и не прыгает при поворотах
	return (cam.Focus.Position - cam.CFrame.Position).Magnitude < 0.9
end

--- ShiftLock: курсор заблокирован по центру экрана
local function IsLockedCenter()
	return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

--- От первого лица вся косметика (кроме волн) временно отключается, чтобы не было визуальных багов
local Cosmetics = {
	Hidden = false,
	Suspended = {},
	Ids = { Aura = true, OrbitAura = true, GlowHat = true, Cape = true, TrailTorso = true, TrailFeet = true, FootTrails = true },
}

function Cosmetics.Update(fp)
	if fp == Cosmetics.Hidden then
		return
	end
	Cosmetics.Hidden = fp
	if fp then
		for id in pairs(Cosmetics.Ids) do
			if IsEnabled(id) and not Cosmetics.Suspended[id] then
				Cosmetics.Suspended[id] = true
				pcall(Modules[id].Disable)
			end
		end
	else
		for id in pairs(Cosmetics.Suspended) do
			Cosmetics.Suspended[id] = nil
			if IsEnabled(id) then
				pcall(Modules[id].Enable)
			end
		end
	end
end

local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
if IsMobile then
	Settings.UiScale = 1 -- на телефоне доступен только масштаб 80%
end
Settings.NotifyV = IsMobile and 1 or 2 -- по умолчанию: телефон - сверху, ПК - снизу
Settings.TargetFov = IsMobile and 20 or 12

-- ============================================================================
-- 4.1 ЗВУКИ ИНТЕРФЕЙСА
-- ============================================================================
local Sfx = { Enabled = true }

function Sfx.Play(name, volume, lifetime)
	if not Sfx.Enabled then
		return nil
	end
	local id = SOUND_IDS[name]
	if not id then
		return nil
	end
	local sound = Create("Sound", {
		Name = "NN_" .. name,
		SoundId = "rbxassetid://" .. tostring(id),
		Volume = volume or 0.6,
		Parent = SoundService,
	})
	sound:Play()
	Debris:AddItem(sound, lifetime or 8)
	return sound
end

--- Звук фиксированной длительности с плавным входом и затуханием.
function Sfx.PlayTimed(name, volume, seconds, fadeIn, fadeOut)
	local sound = Sfx.Play(name, 0, seconds + 1)
	if not sound then
		return nil
	end
	volume = volume or 0.7
	fadeIn = fadeIn or 0.05
	fadeOut = fadeOut or 0.2
	Tween(sound, TweenInfo.new(fadeIn, Enum.EasingStyle.Linear), { Volume = volume })
	task.delay(math.max(seconds - fadeOut, 0), function()
		if sound.Parent then
			Tween(sound, TweenInfo.new(fadeOut, Enum.EasingStyle.Linear), { Volume = 0 })
		end
	end)
	task.delay(seconds, function()
		if sound.Parent then
			sound:Stop()
			sound:Destroy()
		end
	end)
	return sound
end

-- ============================================================================
-- 5. СИСТЕМА УВЕДОМЛЕНИЙ
-- ============================================================================
local Notify = { Enabled = true }
local NOTIFY_WIDTH = IsMobile and 280 or 340

local NotifyHolder = Create("Frame", {
	Name = "Notifications", BackgroundTransparency = 1, Size = UDim2.new(0, NOTIFY_WIDTH + 28, 1, 0), Parent = ScreenGui,
}, {
	Create("UIScale", { Name = "Scale" }),
	Create("UIPadding", {
		Name = "Pad", PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14),
	}),
	Create("UIListLayout", {
		Name = "List", FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10),
	}),
})

--- Положение (лево / центр / право + вверху / внизу) и размер уведомлений
function Notify.Relayout()
	local h = ({ 0, 0.5, 1 })[Settings.NotifyH]
	local top = Settings.NotifyV == 1
	local s = Settings.NotifyScale / 100
	NotifyHolder.AnchorPoint = Vector2.new(h, top and 0 or 1)
	NotifyHolder.Position = UDim2.fromScale(h, top and 0 or 1)
	NotifyHolder.Scale.Scale = s
	NotifyHolder.Size = UDim2.new(0, NOTIFY_WIDTH + 28, 1 / s, 0)
	NotifyHolder.List.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
	NotifyHolder.Pad.PaddingTop = UDim.new(0, top and 56 or 14) -- сверху оставляем место под панель Roblox
end
Notify.Relayout()

local notifyCounter = 0
local activeNotifications = {}

--- opts: Kind ("info"/"error"), Title, Subtitle, Body, Code, Duration (nil = пока не закроют), NoSound
local function BuildNotification(opts)
	notifyCounter += 1
	local isError = opts.Kind == "error"
	local titleText = opts.Title or (isError and T("Ошибка") or T("Уведомления"))
	local offscreenX = (NOTIFY_WIDTH + 60) * (Settings.NotifyH == 1 and -1 or 1) -- въезжает со стороны своего края
	local timed = opts.Duration ~= nil

	local wrapper = Create("Frame", {
		Name = "Notify_" .. notifyCounter,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = notifyCounter,
		Parent = NotifyHolder,
	})

	local card = Make("CanvasGroup", {
		Name = "Card",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(offscreenX, 0),
		GroupTransparency = 1,
		Skin = { BackgroundColor3 = "Background" },
		Parent = wrapper,
	}, {
		Corner(UDim.new(0, 18)),
		Make("UIStroke", { Thickness = 1, Transparency = 0.75, Color = THEME.Error, Skin = (not isError) and { Color = "AccentSoft" } or nil }),
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14),
			PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18),
		}),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
	})

	local function textLabel(props, skinMap)
		local base = {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
			Skin = skinMap,
			Parent = card,
		}
		for key, value in pairs(props) do
			base[key] = value
		end
		return Make("TextLabel", base)
	end

	textLabel({ Name = "Title", LayoutOrder = 1, Font = Enum.Font.GothamBold, TextSize = 21, TextColor3 = THEME.Text, Text = titleText })
	textLabel({ Name = "Subtitle", LayoutOrder = 2, Font = Enum.Font.Gotham, TextSize = 13, Text = opts.Subtitle or "" }, { TextColor3 = "Muted" })
	local bodyLabel = textLabel({ Name = "Body", LayoutOrder = 3, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = THEME.Text, Text = opts.Body or "" })
	Create("UIPadding", { PaddingTop = UDim.new(0, 8), Parent = bodyLabel })

	if opts.Code then
		local footer = textLabel({ Name = "Footer", LayoutOrder = 4, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = THEME.Error, Text = T("Код ошибки: ") .. tostring(opts.Code) })
		Create("UIPadding", { PaddingTop = UDim.new(0, 4), Parent = footer })
	end

	Create("Frame", { Name = "Spacer", LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8), Parent = card })
	local track = Make("Frame", {
		Name = "Progress", LayoutOrder = 6, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3),
		Skin = { BackgroundColor3 = "Panel" }, Parent = card,
	}, { Corner(UDim.new(1, 0)) })
	local fill = Make("Frame", {
		Name = "Fill", BorderSizePixel = 0, Size = timed and UDim2.fromScale(1, 1) or UDim2.fromScale(0, 1),
		BackgroundColor3 = THEME.Error, Skin = (not isError) and { BackgroundColor3 = "AccentSoft" } or nil, Parent = track,
	}, { Corner(UDim.new(1, 0)) })

	local handle = {}
	local closed = false

	local function dismiss()
		if closed then
			return
		end
		closed = true
		for i, entry in ipairs(activeNotifications) do
			if entry == handle then
				table.remove(activeNotifications, i)
				break
			end
		end
		task.spawn(function()
			if not card.Parent then
				return
			end
			local out = Tween(card, TI.In, { Position = UDim2.fromOffset(offscreenX, 0), GroupTransparency = 1 })
			out.Completed:Wait()
			if not wrapper.Parent then
				return
			end
			local height = wrapper.AbsoluteSize.Y
			wrapper.AutomaticSize = Enum.AutomaticSize.None
			wrapper.Size = UDim2.new(1, 0, 0, height)
			local collapse = Tween(wrapper, TI.Fast, { Size = UDim2.new(1, 0, 0, 0) })
			collapse.Completed:Wait()
			wrapper:Destroy()
		end)
	end
	handle.Dismiss = dismiss
	function handle.SetProgress(alpha)
		if fill.Parent then
			Tween(fill, TI.Fast, { Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1) })
		end
	end
	function handle.SetBody(text)
		bodyLabel.Text = text
	end

	local clickArea = Create("TextButton", {
		Name = "Click", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = wrapper,
	})
	clickArea.Activated:Connect(dismiss)

	activeNotifications[#activeNotifications + 1] = handle
	while #activeNotifications > CONFIG.MaxNotifications do
		activeNotifications[1].Dismiss()
	end

	if not opts.NoSound then
		Sfx.Play(isError and "Error" or "Notify", 0.6)
	end
	Tween(card, TI.Medium, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 })
	if timed then
		Tween(fill, TweenInfo.new(opts.Duration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
		task.delay(opts.Duration, dismiss)
	end
	return handle
end

function Notify.Info(body, subtitle, duration, noSound)
	if not Notify.Enabled then
		return nil
	end
	return BuildNotification({ Kind = "info", Subtitle = subtitle or CONFIG.ProjectName, Body = body or "", Duration = duration or CONFIG.NotifyDuration, NoSound = noSound })
end

function Notify.Error(body, code, subtitle, duration)
	return BuildNotification({ Kind = "error", Subtitle = subtitle or T("Описание сообщения"), Body = body or "", Code = code or ERR.TEST, Duration = duration or CONFIG.NotifyDuration })
end

--- Постоянное уведомление с прогресс-баром (закрывается через handle.Dismiss()).
function Notify.Loading(title, subtitle, body, noSound)
	return BuildNotification({ Kind = "info", Title = title, Subtitle = subtitle, Body = body, Duration = nil, NoSound = noSound })
end

-- ============================================================================
-- 6. ВАТЕРМАРКА (она же кнопка открытия меню). Название убрать нельзя.
-- ============================================================================
local Watermark = {
	Visible = false,
	Show = { Fps = true, Ping = true, Nick = true, Tariff = true },
}

do
	local frame = Make("CanvasGroup", {
		Name = "Watermark",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -50),
		Size = UDim2.new(0, 0, 0, 36),
		AutomaticSize = Enum.AutomaticSize.X,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		Skin = { BackgroundColor3 = "Background" },
		Parent = ScreenGui,
	}, {
		Corner(UDim.new(1, 0)),
		Create("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }),
		Create("UIScale", { Name = "Scale" }),
	})
	local stroke = Make("UIStroke", { Thickness = 1, Transparency = 0.2, Skin = { Color = "Stroke" }, Parent = frame })

	local label = Create("TextLabel", {
		Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = THEME.Text, RichText = true, Text = "", Parent = frame,
	})
	Create("UIPadding", { PaddingLeft = UDim.new(0, 42), Parent = label })
	-- логотип NN: две буквы N с общей средней стойкой (пропорции как в макете, без растяжения)
	local LOGO_H, LOGO_W, STEM = 20, 18, 3
	local logo = Create("Frame", {
		Name = "Logo", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(LOGO_W * 2 - STEM, LOGO_H), BackgroundTransparency = 1, ClipsDescendants = true, Parent = frame,
	})
	for i = 0, 2 do
		Make("Frame", {
			Position = UDim2.fromOffset(i * (LOGO_W - STEM), 0), Size = UDim2.fromOffset(STEM, LOGO_H), BorderSizePixel = 0,
			Skin = { BackgroundColor3 = "AccentSoft" }, Parent = logo,
		})
	end
	local dx, dy = LOGO_W - STEM, LOGO_H
	for _, x0 in ipairs({ 0, LOGO_W - STEM }) do
		Make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x0 + LOGO_W / 2, LOGO_H / 2),
			Size = UDim2.fromOffset(STEM + 0.6, math.sqrt(dx * dx + dy * dy) + 2), Rotation = -math.deg(math.atan2(dx, dy)),
			BorderSizePixel = 0, Skin = { BackgroundColor3 = "AccentSoft" }, Parent = logo,
		})
	end

	local button = Create("TextButton", {
		Name = "Click", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = frame,
	})

	local function escapeRich(text)
		return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end
	local displayName = escapeRich(CONFIG.UseDisplayName and LocalPlayer.DisplayName or LocalPlayer.Name)
	local fps, ping = 60, 0

	local function readPing()
		local ok, value = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		if ok and type(value) == "number" then
			return math.floor(value + 0.5)
		end
		local ok2, seconds = pcall(function()
			return LocalPlayer:GetNetworkPing()
		end)
		if ok2 and type(seconds) == "number" then
			return math.floor(seconds * 1000 + 0.5)
		end
		return 0
	end

	--- Название "NN-Hub" выводится всегда - это кнопка меню; остальные поля по желанию.
	local function refresh()
		local parts = { CONFIG.HubName }
		if Watermark.Show.Fps then
			parts[#parts + 1] = string.format("%d FPS", fps)
		end
		if Watermark.Show.Ping then
			parts[#parts + 1] = string.format("%d ms", ping)
		end
		if Watermark.Show.Nick then
			parts[#parts + 1] = displayName
		end
		if Watermark.Show.Tariff then
			parts[#parts + 1] = CONFIG.Plan
		end
		label.Text = table.concat(parts, "   ")
	end
	Watermark.Refresh = refresh
	Skin.OnChange(refresh)
	refresh()

	local frames, accum = 0, 0
	Root:Give(RunService.RenderStepped:Connect(function(dt)
		if not Watermark.Visible then
			frames, accum = 0, 0
			return
		end
		frames += 1
		accum += dt
		if accum >= 0.3 then
			fps = math.floor(frames / accum + 0.5)
			frames, accum = 0, 0
			ping = readPing()
			refresh()
		end
	end))

	button.MouseEnter:Connect(function()
		Tween(stroke, TI.Fast, { Color = THEME.AccentSoft, Transparency = 0 })
	end)
	button.MouseLeave:Connect(function()
		Tween(stroke, TI.Fast, { Color = THEME.Stroke, Transparency = 0.2 })
	end)
	button.Activated:Connect(function()
		if Watermark.OnClick then
			Watermark.OnClick()
		end
	end)

	local function positions()
		local h = ({ 0, 0.5, 1 })[Settings.WmH]
		local top = Settings.WmV == 1
		local xOff = h == 0 and 14 or (h == 1 and -14 or 0)
		local shown = UDim2.new(h, xOff, top and 0 or 1, top and 12 or -12)
		local hidden = UDim2.new(h, xOff, top and 0 or 1, top and -60 or 60)
		return h, top, shown, hidden
	end

	--- Применяет размер и положение (лево/центр/право + вверху/внизу)
	function Watermark.Relayout(instant)
		local h, top, shown, hidden = positions()
		frame.AnchorPoint = Vector2.new(h, top and 0 or 1)
		frame.Scale.Scale = Settings.WmScale / 100
		if Watermark.Visible then
			if instant then
				frame.Position = shown
			else
				Tween(frame, TI.Medium, { Position = shown })
			end
		else
			frame.Position = hidden
		end
	end

	function Watermark.SetVisible(state)
		Watermark.Visible = state
		local h, top, shown, hidden = positions()
		frame.AnchorPoint = Vector2.new(h, top and 0 or 1)
		if state then
			frame.Visible = true
			ping = readPing()
			refresh()
			Tween(frame, TI.Slow, { Position = shown, GroupTransparency = 0 })
		else
			local tw = Tween(frame, TI.In, { Position = hidden, GroupTransparency = 1 })
			tw.Completed:Connect(function()
				if not Watermark.Visible then
					frame.Visible = false
				end
			end)
		end
	end
	Watermark.Relayout(true)
end


-- ----------------------------------------------------------------------------
-- 8.11f Trail: нормальный след с настройками (длина, время жизни, ширина), режимы "от торса" / "от ног"
-- От торса: плоская лента. От ног: лента всегда повёрнута к камере (FaceCamera), без плоскости.
-- ----------------------------------------------------------------------------
local function makeTrailModule(mode)
	local M = {}
	local maid
	local live = {}

	local function apply(entry)
		entry.Trail.Lifetime = Settings.TrailLife * 0.1
		entry.Trail.MaxLength = Settings.TrailLength
		local half = Settings.TrailWidth * 0.05
		entry.A0.Position = entry.Base + Vector3.new(0, half, 0)
		entry.A1.Position = entry.Base - Vector3.new(0, half, 0)
	end

	function M.Refresh()
		for _, entry in ipairs(live) do
			if entry.Trail.Parent then
				apply(entry)
			end
		end
	end

	function M.Enable()
		maid = Maid.new()
		live = {}
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end
			local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
			local targets = {}
			if mode == "torso" then
				local torso = char:WaitForChild(r15 and "UpperTorso" or "Torso", 5)
				if torso then
					targets[1] = { Part = root, Base = root.CFrame:PointToObjectSpace(torso.Position) }
				end
			else
				for _, name in ipairs(r15 and { "LeftFoot", "RightFoot" } or { "Left Leg", "Right Leg" }) do
					local part = char:WaitForChild(name, 5)
					if part then
						targets[#targets + 1] = { Part = root, Base = root.CFrame:PointToObjectSpace(part.Position) + Vector3.new(0, -part.Size.Y / 2 + 0.15, 0) }
					end
				end
			end
			if not isAlive() then
				return
			end

			local entries = {}
			for _, target in ipairs(targets) do
				local a0 = Create("Attachment", { Parent = target.Part })
				local a1 = Create("Attachment", { Parent = target.Part })
				local trail = Create("Trail", {
					Attachment0 = a0, Attachment1 = a1, MinLength = 0.05, FaceCamera = mode == "feet",
					LightEmission = 1, LightInfluence = 0, Enabled = false, Color = Palette.Sequence(),
					Transparency = NS({ NSK(0, 0.1), NSK(1, 1) }), WidthScale = NS({ NSK(0, 1), NSK(1, 0) }),
					Parent = target.Part,
				})
				local entry = { Trail = trail, A0 = a0, A1 = a1, Base = target.Base }
				apply(entry)
				cmaid:Give(trail)
				cmaid:Give(a0)
				cmaid:Give(a1)
				entries[#entries + 1] = entry
				live[#live + 1] = entry
			end

			local function applyColors()
				local sequence = Palette.Sequence()
				for _, entry in ipairs(entries) do
					entry.Trail.Color = sequence
				end
			end
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))

			local smooth, colorTimer = 0, 0
			cmaid:Give(RunService.Heartbeat:Connect(function(dt)
				if not root.Parent then
					return
				end
				smooth += (root.AssemblyLinearVelocity.Magnitude - smooth) * ExpAlpha(10, dt)
				local moving = smooth > 3
				for _, entry in ipairs(entries) do
					if entry.Trail.Enabled ~= moving then
						entry.Trail.Enabled = moving
					end
				end
				if Palette.IsRainbow() then
					colorTimer += dt
					if colorTimer > 0.1 then
						colorTimer = 0
						applyColors()
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		live = {}
	end

	return M
end

Modules.TrailTorso = makeTrailModule("torso")
Modules.TrailFeet = makeTrailModule("feet")

-- ----------------------------------------------------------------------------
-- 7.2 Aura: частицы вокруг тела + мягкое свечение, которое дышит и растёт со скоростью
-- ----------------------------------------------------------------------------
Modules.Aura = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not root or not isAlive() then
				return
			end
			local level = AURA_LEVELS[Settings.AuraLevel]

			-- Контейнеры-Attachment на трёх высотах тела; в каждом два эмиттера
			local emitterData = {}
			for _, height in ipairs({ -1.4, 0, 1.4 }) do
				local att = Create("Attachment", { Name = "NN_AuraContainer", Position = Vector3.new(0, height, 0), Parent = root })
				cmaid:Give(att)

				-- Лёгкие "мотыльки": медленно плывут вверх и тают
				local motes = Create("ParticleEmitter", {
					Name = "NN_Motes",
					Color = Palette.Sequence(),
					LightEmission = 1,
					LightInfluence = 0,
					Size = NS({ NSK(0, 0), NSK(0.2, 0.45), NSK(1, 0) }),
					Transparency = NS({ NSK(0, 1), NSK(0.15, 0.2), NSK(1, 1) }),
					Lifetime = NumberRange.new(1.2, 2.4),
					Rate = 6 * level.Rate,
					Speed = NumberRange.new(0.5, 2.5),
					SpreadAngle = Vector2.new(180, 180),
					Drag = 1.5,
					Acceleration = Vector3.new(0, 1.2, 0),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-60, 60),
					LockedToPart = false,
					Parent = att,
				})
				-- Редкие яркие искры, быстро взлетают
				local embers = Create("ParticleEmitter", {
					Name = "NN_Embers",
					Color = Palette.Sequence(),
					LightEmission = 1,
					LightInfluence = 0,
					Size = NS({ NSK(0, 0.25), NSK(1, 0) }),
					Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
					Lifetime = NumberRange.new(0.6, 1.1),
					Rate = 2.5 * level.Rate,
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(60, 60),
					Acceleration = Vector3.new(0, 5, 0),
					LockedToPart = false,
					Parent = att,
				})
				emitterData[#emitterData + 1] = { Emitter = motes, Base = 6 * level.Rate }
				emitterData[#emitterData + 1] = { Emitter = embers, Base = 2.5 * level.Rate }
			end

			-- Свечение: несколько вложенных полупрозрачных кругов дают мягкий радиальный градиент
			local glow = Create("BillboardGui", {
				Name = "NN_AuraGlow",
				Adornee = root,
				AlwaysOnTop = false,
				LightInfluence = 0,
				Size = UDim2.fromScale(level.Glow, level.Glow),
				Parent = root,
			})
			cmaid:Give(glow)
			local layers = {}
			for i, scale in ipairs({ 1, 0.82, 0.66, 0.52, 0.4, 0.3 }) do
				layers[i] = Create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(scale, scale),
					BackgroundTransparency = 0.94,
					BorderSizePixel = 0,
					Parent = glow,
				}, { Corner(UDim.new(1, 0)) })
			end

			local function applyColors()
				local A, B = Palette.GetColors()
				local sequence = Palette.Sequence()
				for _, data in ipairs(emitterData) do
					data.Emitter.Color = sequence
				end
				for i, layer in ipairs(layers) do
					layer.BackgroundColor3 = A:Lerp(B, (i - 1) / (#layers - 1))
				end
			end
			applyColors()
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))

			local smooth, rateTimer = 0, 0
			cmaid:Give(RunService.Heartbeat:Connect(function(dt)
				if not root.Parent then
					return
				end
				local speed = root.AssemblyLinearVelocity.Magnitude
				smooth += (speed - smooth) * ExpAlpha(8, dt)

				-- Размер свечения = база * (1 + дыхание sin + прирост от скорости)
				local pulse = 1 + math.sin(os.clock() * 2.2) * 0.07 + math.clamp(smooth / 80, 0, 0.2)
				local size = level.Glow * pulse
				glow.Size = UDim2.fromScale(size, size)

				rateTimer += dt
				if rateTimer > 0.15 then
					rateTimer = 0
					local boost = 1 + math.clamp(smooth / 25, 0, 1.5) -- в движении частиц больше
					for _, data in ipairs(emitterData) do
						data.Emitter.Rate = data.Base * boost
					end
					if Palette.IsRainbow() then
						applyColors()
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.3 FootTrails: светящиеся отпечатки на полу (пул деталей, без спама Instance)
-- ----------------------------------------------------------------------------
Modules.FootTrails = (function()
	local M = {}
	local maid
	local pool, all = {}, {}

	local function release(rec)
		if rec.Tween then
			rec.Tween:Cancel()
			rec.Tween = nil
		end
		rec.Part.Parent = nil
		pool[#pool + 1] = rec
	end

	local function newRecord()
		local part = Create("Part", {
			Name = "NN_Footprint",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder, -- ось цилиндра = X, поэтому ставим её вдоль нормали
			Size = Vector3.new(0.05, 1.3, 0.8),
			Transparency = 1,
		})
		local sparks = Create("ParticleEmitter", {
			Rate = 0,
			Lifetime = NumberRange.new(0.25, 0.5),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, -12, 0),
			Drag = 2,
			Size = NS({ NSK(0, 0.28), NSK(1, 0) }),
			Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			EmissionDirection = Enum.NormalId.Right, -- локальная +X = нормаль поверхности
			Parent = part,
		})
		local rec = { Part = part, Sparks = sparks, Tween = nil }
		all[#all + 1] = rec
		return rec
	end

	--- Ставит отпечаток: forward лежит в плоскости поверхности, side = -1 (левая) / +1 (правая нога)
	local function place(position, normal, forward, side, big)
		local rec = table.remove(pool) or newRecord()
		if rec.Tween then
			rec.Tween:Cancel()
			rec.Tween = nil
		end
		local part = rec.Part
		local A, B = Palette.GetColors()
		local color = side > 0 and A or B
		local length = big and 1.7 or 1.25
		local width = big and 1.0 or 0.75

		local right = forward:Cross(normal)
		local center = position + right * side * 0.42 + normal * 0.04

		part.Size = Vector3.new(0.05, length, width)
		part.CFrame = CFrame.fromMatrix(center, normal, forward) -- X = нормаль, Y = направление шага
		part.Color = color
		part.Transparency = 0.2
		part.Parent = FxFolder
		rec.Sparks.Color = ColorSequence.new(color)
		rec.Sparks:Emit(big and 6 or 3)

		local tw = TweenService:Create(part, TweenInfo.new(big and 1.6 or 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Transparency = 1,
			Size = Vector3.new(0.05, length * 0.55, width * 0.55),
		})
		rec.Tween = tw
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and rec.Tween == tw then
				release(rec)
			end
		end)
		tw:Play()
	end

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end

			local lastPos = root.Position
			local travelled = 0 -- пройденная по земле дистанция с прошлого шага
			local side = 1

			cmaid:Give(RunService.Heartbeat:Connect(function()
				if humanoid.Health <= 0 then
					return
				end
				local pos = root.Position
				local dx, dz = pos.X - lastPos.X, pos.Z - lastPos.Z
				lastPos = pos

				-- В воздухе следов нет; дистанция обнуляется
				if humanoid.FloorMaterial == Enum.Material.Air then
					travelled = 0
					return
				end
				local moved = math.sqrt(dx * dx + dz * dz)
				if moved > 6 then -- телепорт
					travelled = 0
					return
				end
				local vel = root.AssemblyLinearVelocity
				local horizontal = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
				if horizontal < 2 then
					travelled = 0
					return
				end

				travelled += moved
				local sprinting = horizontal > 20
				local stride = sprinting and 3.4 or 2.3 -- расстояние между шагами
				if travelled < stride then
					return
				end
				travelled = 0

				-- Луч вниз находит пол прямо под ногами
				local result = Raycast(root.Position, Vector3.new(0, -6, 0), char, true)
				if not result then
					return
				end
				local forward = Vector3.new(vel.X, 0, vel.Z)
				forward = forward - result.Normal * forward:Dot(result.Normal) -- проекция на плоскость пола
				if forward.Magnitude < 1e-3 then
					return
				end
				side = -side
				place(result.Position, result.Normal, forward.Unit, side, sprinting)
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		for _, rec in ipairs(all) do
			if rec.Tween then
				rec.Tween:Cancel()
				rec.Tween = nil
			end
			rec.Part:Destroy()
		end
		pool, all = {}, {}
	end

	return M
end)()


-- ----------------------------------------------------------------------------
-- 7.4 Общие хелперы экипировки и свечения
-- ----------------------------------------------------------------------------
--- Мягкое свечение из вложенных полупрозрачных кругов (BillboardGui, размер в студах)
local function BuildGlow(parent, adornee, studs, alpha)
	local gui = Create("BillboardGui", {
		Name = "NN_Glow", Adornee = adornee, AlwaysOnTop = false, LightInfluence = 0,
		Size = UDim2.fromScale(studs, studs), Parent = parent,
	})
	local layers = {}
	for i, scale in ipairs({ 1, 0.78, 0.58, 0.4, 0.26 }) do
		layers[i] = Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(scale, scale), BackgroundTransparency = alpha or 0.9, BorderSizePixel = 0, Parent = gui,
		}, { Corner(UDim.new(1, 0)) })
	end
	return gui, layers
end

local function GearColor()
	return GEAR_COLORS[Settings.GearColor].Color
end

local function ApplyGearLook(part, material, color)
	part.Material = material
	part.Color = color
	part.Reflectance = 0
	if material == Enum.Material.Glass then
		part.Transparency = 0.35
		part.Reflectance = 0.1
	elseif material == Enum.Material.Neon then
		part.Transparency = 0.08
	else
		part.Transparency = 0
	end
end

local function GetTorso(char, humanoid)
	return char:WaitForChild(humanoid.RigType == Enum.HumanoidRigType.R15 and "UpperTorso" or "Torso", 10)
end

-- ----------------------------------------------------------------------------
-- 7.5 Cape: плащ ИЗ ОДНОГО БЛОКА на шарнире (пружина зависит от скорости и падения)
-- ----------------------------------------------------------------------------
Modules.Cape = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end
			local torso = GetTorso(char, humanoid)
			if not torso or not isAlive() then
				return
			end
			local torsoName = torso.Name

			local width = math.clamp(torso.Size.X * 0.95, 1.4, 2.4)
			local height, thickness = 3.3, 0.1
			local anchorLocal = Vector3.new(0, torso.Size.Y * 0.5 - 0.1, torso.Size.Z * 0.5 + 0.05)

			local block = Create("Part", {
				Name = "NN_Cape", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
				Massless = true, CastShadow = false, Size = Vector3.new(width, height, thickness), Parent = FxFolder,
			})
			cmaid:Give(block)
			ApplyGearLook(block, CAPE_MATERIALS[Settings.CapeMaterial].Material, GearColor())

			-- Две пружины: наклон назад (angle) и раскачивание в стороны (roll)
			local angle, angVel, roll, rollVel = 0.05, 0, 0, 0
			cmaid:Give(RunService.RenderStepped:Connect(function(dt)
				if not root.Parent then
					return
				end
				-- торс ищется заново каждый кадр: при смене аватара плащ не слетает
				local torso = char:FindFirstChild(torsoName) or root
				dt = math.min(dt, 0.1)
				local rootCF = root.CFrame
				local vel = root.AssemblyLinearVelocity
				local forwardSpeed = vel:Dot(rootCF.LookVector)
				local sideSpeed = vel:Dot(rootCF.RightVector)
				local speedFactor = math.clamp(vel.Magnitude / 30, 0, 1)

				-- Бег вперёд отбрасывает плащ назад; падение раздувает его вверх
				local target = 0.05 + math.clamp(forwardSpeed * 0.035, 0, 1.0)
				target += math.clamp(-vel.Y * 0.012, 0, 0.9)
				target += math.sin(os.clock() * 9) * 0.04 * speedFactor
				local rollTarget = math.clamp(-sideSpeed * 0.02, -0.5, 0.5)

				local k, c = 110, 11
				angVel += ((target - angle) * k - angVel * c) * dt
				angle = math.clamp(angle + angVel * dt, 0.03, 1.45)
				rollVel += ((rollTarget - roll) * k - rollVel * c) * dt
				roll += rollVel * dt

				local anchor = torso.CFrame:PointToWorldSpace(anchorLocal)
				local torsoCF = torso.CFrame
				local rot = torsoCF - torsoCF.Position -- ориентация берётся от торса: плащ как приклеенный
				-- шарнир наверху: поворот вокруг X отклоняет низ блока назад (+Z корня)
				block.CFrame = CFrame.new(anchor) * rot * CFrame.Angles(-angle, 0, roll) * CFrame.new(0, -height / 2, thickness / 2)
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.7 OrbitAura: шары на орбитах с лентами; у каждого шара своя пружина (bounce при ходьбе и прыжке)
-- ----------------------------------------------------------------------------
Modules.OrbitAura = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not root or not isAlive() then
				return
			end
			local folder = Create("Folder", { Name = "NN_OrbitAura", Parent = FxFolder })
			cmaid:Give(folder)

			local orbs = {}
			for i = 1, Settings.OrbitCount do
				local part = Create("Part", {
					Name = "Orb" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5),
					Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false,
					CanTouch = false, CastShadow = false, Parent = folder,
				})
				local a0 = Create("Attachment", { Position = Vector3.new(0, 0.28, 0), Parent = part })
				local a1 = Create("Attachment", { Position = Vector3.new(0, -0.28, 0), Parent = part })
				local trail = Create("Trail", {
					Attachment0 = a0, Attachment1 = a1, Lifetime = 0.9, MinLength = 0.02, FaceCamera = true,
					LightEmission = 1, LightInfluence = 0,
					Transparency = NS({ NSK(0, 0.05), NSK(1, 1) }),
					WidthScale = NS({ NSK(0, 1), NSK(1, 0.1) }),
					Parent = part,
				})
				local _, layers = BuildGlow(part, part, 2.4, 0.9)
				local ring = (i - 1) % 2 + 1
				orbs[i] = {
					Part = part, Trail = trail, Layers = layers, Ring = ring,
					Phase = math.floor((i - 1) / 2) * (math.pi * 2 / math.ceil(Settings.OrbitCount / 2)),
					Dir = ring == 1 and 1 or -0.8,
					-- пружина: разная жёсткость и "ленивость" у каждого шара, чтобы не выглядели приклеенными
					Off = Vector3.zero, OffVel = Vector3.zero, K = 45 + i * 9, Lag = 0.05 + i * 0.006,
				}
			end

			local function applyColors()
				local A, B = Palette.GetColors()
				for i, orb in ipairs(orbs) do
					local c = (i % 2 == 0) and A or B
					orb.Part.Color = c
					orb.Trail.Color = ColorSequence.new(c, (i % 2 == 0) and B or A)
					for _, layer in ipairs(orb.Layers) do
						layer.BackgroundColor3 = c
					end
				end
			end
			applyColors()
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))

			local parts, cframes = {}, {}
			for i, orb in ipairs(orbs) do
				parts[i] = orb.Part
				cframes[i] = CFrame.new()
			end

			local angleBase, colorTimer, smooth = 0, 0, 0
			cmaid:Give(RunService.RenderStepped:Connect(function(dt)
				if not root.Parent then
					return
				end
				dt = math.min(dt, 0.1)
				local vel = root.AssemblyLinearVelocity
				local horizontal = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
				smooth += (vel.Magnitude - smooth) * ExpAlpha(6, dt)
				local speedFactor = math.clamp(horizontal / 20, 0, 1)
				angleBase += dt * 1.5 * (1 + math.clamp(smooth / 40, 0, 0.8))
				local t = os.clock()
				-- покачивание в такт шагам
				local bob = math.sin(t * (7 + speedFactor * 3)) * 0.18 * speedFactor
				local center = root.Position + Vector3.new(0, 0.3 + math.sin(t * 1.3) * 0.2, 0)
				local yaw = t * 0.3

				for i, orb in ipairs(orbs) do
					-- цель пружины: шар отстаёт от движения (бег, прыжок, падение) и затем возвращается с отскоком
					local target = Vector3.new(-vel.X, -vel.Y * 0.6, -vel.Z) * orb.Lag
					if target.Magnitude > 1.8 then
						target = target.Unit * 1.8
					end
					local acc = (target - orb.Off) * orb.K - orb.OffVel * 7
					orb.OffVel += acc * dt
					orb.Off += orb.OffVel * dt

					local tilt = orb.Ring == 1 and math.rad(28) or math.rad(-28)
					local plane = CFrame.new(center) * CFrame.Angles(0, yaw + (orb.Ring - 1) * math.pi / 2, 0) * CFrame.Angles(0, 0, tilt)
					local theta = angleBase * orb.Dir + orb.Phase
					local local_ = Vector3.new(math.cos(theta) * 3.4, 0, math.sin(theta) * 2.9)
					local bobI = (i % 2 == 0) and bob * 0.4 or -bob * 0.4
					cframes[i] = CFrame.new(plane:PointToWorldSpace(local_) + orb.Off + Vector3.new(0, bob + bobI, 0))
				end
				Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)

				if Palette.IsRainbow() then
					colorTimer += dt
					if colorTimer > 0.1 then
						colorTimer = 0
						applyColors()
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.8 GlowHat: коническая шляпа из светящихся лучей (Beam) - без блоков и текстур
-- ----------------------------------------------------------------------------
Modules.GlowHat = (function()
	local M = {}
	local maid
	local SIDES = 12

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local head = char:WaitForChild("Head", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not head or not root or not isAlive() then
				return
			end
			-- шляпа крепится к корню (его не заменяет смена внешности); смещение головы берётся один раз
			local headOffset = root.CFrame:PointToObjectSpace(head.Position)
			local baseY = head.Size.Y * 0.5 - 0.05
			local brimR, hatH = 1.65, 0.75 -- широкие поля и низкий конус
			local midH = 0.38
			local midR = brimR * (1 - midH / hatH)

			local function point(radius, height, k)
				local a = (k - 1) / SIDES * math.pi * 2
				return Vector3.new(math.cos(a) * radius, baseY + height, math.sin(a) * radius)
			end
			local function att(pos)
				local a = Create("Attachment", { Position = headOffset + pos, Parent = root })
				cmaid:Give(a)
				return a
			end

			local brim, mid = {}, {}
			for k = 1, SIDES do
				brim[k] = att(point(brimR, -0.1, k))
				mid[k] = att(point(midR, midH, k))
			end
			local tip = att(Vector3.new(0, baseY + hatH, 0))

			local beams = {}
			local function beam(a0, a1, width)
				local b = Create("Beam", {
					Attachment0 = a0, Attachment1 = a1, Width0 = width, Width1 = width, Segments = 1,
					LightEmission = 1, LightInfluence = 0, FaceCamera = true,
					Transparency = NS(0.1), Parent = root,
				})
				cmaid:Give(b)
				beams[#beams + 1] = b
			end
			for k = 1, SIDES do
				local nxt = k % SIDES + 1
				beam(brim[k], tip, 0.05)        -- рёбра конуса
				beam(brim[k], brim[nxt], 0.09)  -- поля шляпы
				beam(mid[k], mid[nxt], 0.045)   -- средний обруч
			end

			-- Мягкое свечение вокруг шляпы и искры на кончике
			local gui, layers = BuildGlow(root, root, 3.4, 0.93)
			gui.StudsOffsetWorldSpace = Vector3.new(0, headOffset.Y + baseY + 0.3, 0)
			cmaid:Give(gui)
			local sparkAtt = att(Vector3.new(0, baseY + hatH, 0))
			local sparks = Create("ParticleEmitter", {
				Rate = 4, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 1.5, 0),
				Size = NS({ NSK(0, 0.25), NSK(1, 0) }), Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
				LightEmission = 1, LightInfluence = 0, Parent = sparkAtt,
			})

			local function applyColors()
				local A, B = Palette.GetColors()
				local seq = ColorSequence.new(A, B)
				for _, b in ipairs(beams) do
					b.Color = seq
				end
				sparks.Color = Palette.Sequence()
				for i, layer in ipairs(layers) do
					layer.BackgroundColor3 = A:Lerp(B, (i - 1) / (#layers - 1))
				end
			end
			applyColors()
			cmaid:Give(Palette.Changed.Event:Connect(applyColors))
			if Palette.IsRainbow() or true then
				local timer = 0
				cmaid:Give(RunService.Heartbeat:Connect(function(dt)
					timer += dt
					if timer > 0.12 then
						timer = 0
						if Palette.IsRainbow() then
							applyColors()
						end
					end
				end))
			end
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 7.9 WalkWaves: волны от шагов, прыжка и приземления (интервал и дальность настраиваются)
-- ----------------------------------------------------------------------------
Modules.WalkWaves = (function()
	local M = {}
	local maid
	local pool, all = {}, {}

	local function release(rec)
		if rec.Tweens then
			for _, tw in ipairs(rec.Tweens) do
				tw:Cancel()
			end
			rec.Tweens = nil
		end
		rec.Part.Parent = nil
		pool[#pool + 1] = rec
	end

	local function newRing()
		local part = Create("Part", {
			Name = "NN_Wave", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			CastShadow = false, Transparency = 1, Size = Vector3.new(0.5, 0.05, 0.5),
		})
		local surface = Create("SurfaceGui", {
			Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(256, 256), LightInfluence = 0, Parent = part,
		})
		pcall(function()
			surface.Brightness = 3 -- неоновая яркость
		end)
		-- два вложенных кольца: широкое мягкое свечение и тонкое яркое ядро
		local glow = Create("UIStroke", { Thickness = 30, Transparency = 0.75 })
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
			BackgroundTransparency = 1, Parent = surface,
		}, { Corner(UDim.new(1, 0)), glow })
		local stroke = Create("UIStroke", { Thickness = 8, Transparency = 0.05 })
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
			BackgroundTransparency = 1, Parent = surface,
		}, { Corner(UDim.new(1, 0)), stroke })
		local rec = { Part = part, Stroke = stroke, Glow = glow }
		all[#all + 1] = rec
		return rec
	end

	local function ripple(position, normal, diameter, duration, color, delay)
		local function spawn()
			local rec = table.remove(pool) or newRing()
			if rec.Tweens then
				for _, tw in ipairs(rec.Tweens) do
					tw:Cancel()
				end
			end
			rec.Part.Size = Vector3.new(0.6, 0.05, 0.6)
			rec.Part.CFrame = CFrame.lookAt(position + normal * 0.05, position + normal * 1.05) * CFrame.Angles(-math.pi / 2, 0, 0)
			rec.Stroke.Color = color:Lerp(Color3.new(1, 1, 1), 0.4) -- светлое ядро
			rec.Stroke.Transparency = 0.05
			rec.Glow.Color = color
			rec.Glow.Transparency = 0.7
			rec.Part.Parent = FxFolder
			local grow = TweenService:Create(rec.Part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(diameter, 0.05, diameter) })
			local fade = TweenService:Create(rec.Stroke, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			local fadeGlow = TweenService:Create(rec.Glow, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			rec.Tweens = { grow, fade, fadeGlow }
			grow.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and rec.Tweens and rec.Tweens[1] == grow then
					release(rec)
				end
			end)
			grow:Play()
			fade:Play()
			fadeGlow:Play()
		end
		if delay and delay > 0 then
			task.delay(delay, spawn)
		else
			spawn()
		end
	end

	local function floorBelow(root, char)
		return Raycast(root.Position, Vector3.new(0, -7, 0), char, true)
	end

	--- Дальность волн (радиус, студы) -> диаметр кольца и длительность расхождения
	local function sizes(multiplier)
		local diameter = Settings.WaveRange * 2 * (multiplier or 1)
		return diameter, math.clamp(0.55 + Settings.WaveRange * 0.05, 0.6, 1.8)
	end

	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end

			local timer, flip = 0, false
			cmaid:Give(RunService.Heartbeat:Connect(function(dt)
				if humanoid.Health <= 0 then
					return
				end
				timer += dt
				if humanoid.FloorMaterial == Enum.Material.Air then
					return
				end
				local vel = root.AssemblyLinearVelocity
				local horizontal = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
				if horizontal < 2 then
					return
				end
				-- интервал между волнами задаётся в секундах (шаг слайдера 0.1 с)
				if timer < Settings.WaveInterval * 0.1 then
					return
				end
				timer = 0
				local hit = floorBelow(root, char)
				if hit then
					flip = not flip
					local A, B = Palette.GetColors()
					local c = flip and A or B
					local sprinting = horizontal > 20
					local d, dur = sizes(sprinting and 1.3 or 1)
					ripple(hit.Position, hit.Normal, d, dur, c, 0)
					ripple(hit.Position, hit.Normal, d * 0.55, dur * 0.8, c, 0.1)
				end
			end))

			cmaid:Give(humanoid.StateChanged:Connect(function(_, new)
				if new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Landed then
					local hit = floorBelow(root, char)
					if hit then
						local A, B = Palette.GetColors()
						local big = new == Enum.HumanoidStateType.Landed
						local d, dur = sizes(big and 1.6 or 1.1)
						ripple(hit.Position, hit.Normal, d, dur, A, 0)
						ripple(hit.Position, hit.Normal, d * 0.6, dur * 0.8, B, 0.12)
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		for _, rec in ipairs(all) do
			if rec.Tweens then
				for _, tw in ipairs(rec.Tweens) do
					tw:Cancel()
				end
				rec.Tweens = nil
			end
			rec.Part:Destroy()
		end
		pool, all = {}, {}
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.1 HitFX: 3D-взрыв частиц и колец в точке клика / при анимации атаки
-- ----------------------------------------------------------------------------
Modules.HitFX = (function()
	local M = {}
	local maid
	local lastBurst = 0

	local ATTACK_KEYWORDS = { "attack", "slash", "swing", "punch", "hit", "strike", "kick", "stab", "swipe", "melee", "combo" }

	--- Публичная функция-хук: Modules.HitFX.Burst(позиция, нормаль, масштаб)
	--- Доступна всегда (в т.ч. через _G.NNProject.HitBurst), даже если модуль выключен.
	function M.Burst(position, normal, scale)
		normal = normal or Vector3.yAxis
		scale = scale or 1
		local A, B = Palette.GetColors()
		local sequence = Palette.Sequence()

		-- Ось Y якоря = нормаль поверхности (EmissionDirection.Top выстреливает вдоль неё)
		local orient = CFrame.lookAt(position, position + normal) * CFrame.Angles(-math.pi / 2, 0, 0)

		local anchor = Create("Part", {
			Name = "NN_HitFX",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Transparency = 1,
			Size = Vector3.new(0.2, 0.2, 0.2),
			CFrame = orient,
			Parent = FxFolder,
		})

		-- Искры: конус вокруг нормали, гравитация и сопротивление воздуха
		local sparks = Create("ParticleEmitter", {
			Rate = 0,
			Color = sequence,
			Lifetime = NumberRange.new(0.35, 0.8),
			Speed = NumberRange.new(18 * scale, 42 * scale),
			SpreadAngle = Vector2.new(55, 55),
			Drag = 2.5,
			Acceleration = Vector3.new(0, -35, 0),
			Size = NS({ NSK(0, 0.55), NSK(1, 0) }),
			Transparency = NS({ NSK(0, 0), NSK(0.7, 0.2), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
			EmissionDirection = Enum.NormalId.Top,
			Parent = anchor,
		})
		sparks:Emit(math.floor(26 * scale))

		-- Вспышка: один большой быстрый спрайт
		local flash = Create("ParticleEmitter", {
			Rate = 0,
			Color = ColorSequence.new(B),
			Lifetime = NumberRange.new(0.18, 0.25),
			Speed = NumberRange.new(0, 0),
			Size = NS({ NSK(0, 3 * scale), NSK(1, 8 * scale) }),
			Transparency = NS({ NSK(0, 0.2), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			Parent = anchor,
		})
		flash:Emit(1)

		-- Медленные угольки
		local embers = Create("ParticleEmitter", {
			Rate = 0,
			Color = sequence,
			Lifetime = NumberRange.new(0.8, 1.3),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(80, 80),
			Acceleration = Vector3.new(0, 4, 0),
			Size = NS({ NSK(0, 0.35), NSK(1, 0) }),
			Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
			LightEmission = 1,
			LightInfluence = 0,
			EmissionDirection = Enum.NormalId.Top,
			Parent = anchor,
		})
		embers:Emit(10)

		-- Кольцо-ударная волна, лежащее на поверхности (SurfaceGui на тонкой детали)
		local ringPart = Create("Part", {
			Name = "NN_Ring",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Size = Vector3.new(0.5, 0.05, 0.5),
			CFrame = CFrame.lookAt(position + normal * 0.06, position + normal * 1.06) * CFrame.Angles(-math.pi / 2, 0, 0),
			Parent = FxFolder,
		})
		local surface = Create("SurfaceGui", {
			Face = Enum.NormalId.Top,
			SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(256, 256), -- фиксированный холст: кольцо масштабируется вместе с деталью
			LightInfluence = 0,
			Parent = ringPart,
		})
		local ringStroke = Create("UIStroke", { Color = A, Thickness = 14, Transparency = 0 })
		Create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = surface,
		}, { Corner(UDim.new(1, 0)), ringStroke })
		local d = 18 * scale
		Tween(ringPart, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d, 0.05, d) })
		Tween(ringStroke, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })

		-- Второе кольцо: всегда лицом к камере, чуть позже
		local billboard = Create("BillboardGui", {
			Adornee = anchor,
			Size = UDim2.fromScale(0.5, 0.5), -- масштаб BillboardGui = студы
			StudsOffsetWorldSpace = normal * 0.8,
			LightInfluence = 0,
			Parent = anchor,
		})
		local bbStroke = Create("UIStroke", { Color = B, Thickness = 4, Transparency = 0.1 })
		Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = billboard }, { Corner(UDim.new(1, 0)), bbStroke })
		task.delay(0.06, function()
			if billboard.Parent then
				Tween(billboard, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromScale(10 * scale, 10 * scale) })
				Tween(bbStroke, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			end
		end)

		Debris:AddItem(anchor, 1.8)
		Debris:AddItem(ringPart, 0.9)
	end

	function M.Enable() end
	function M.Disable() end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.3 ScreenShake: модульная тряска камеры (sin или Perlin-шум), несколько тряск складываются
-- ----------------------------------------------------------------------------
Modules.ScreenShake = (function()
	local M = {}
	local BIND = "NNProject_ScreenShake"
	local active = {}
	local bound = false
	local lastOffset = nil
	local maid

	M.Presets = {
		Light = { 0.12, 0.20 },
		Medium = { 0.30, 0.35 },
		Heavy = { 0.70, 0.55 },
		Explosion = { 1.40, 0.90, { Frequency = 30, Rotation = 1.4 } },
	}

	local function unbind()
		if not bound then
			return
		end
		bound = false
		RunService:UnbindFromRenderStep(BIND)
	end

	-- Выполняется сразу ПОСЛЕ камерного скрипта Roblox (RenderPriority.Camera + 1):
	-- стандартная камера каждый кадр пересчитывает CFrame с нуля, поэтому смещение не накапливается.
	local function step()
		local cam = GetCamera()
		if not cam then
			return
		end
		-- Для Scriptable-камеры (её CFrame никто не сбрасывает) снимаем прошлое смещение вручную
		if lastOffset then
			if cam.CameraType == Enum.CameraType.Scriptable then
				cam.CFrame = cam.CFrame * lastOffset:Inverse()
			end
			lastOffset = nil
		end
		if #active == 0 then
			task.defer(unbind)
			return
		end

		local now = os.clock()
		local px, py, pz, rx, ry, rz = 0, 0, 0, 0, 0, 0
		for i = #active, 1, -1 do
			local s = active[i]
			local elapsed = now - s.Start
			if elapsed >= s.Duration then
				table.remove(active, i)
			else
				-- Амплитуда = интенсивность * (1 - прогресс)^Decay * плавный вход
				local alpha = elapsed / s.Duration
				local fadeIn = math.min(elapsed / s.FadeIn, 1)
				local amp = s.Intensity * ((1 - alpha) ^ s.Decay) * fadeIn
				local t = elapsed * s.Frequency
				local nx, ny, nz
				if s.Mode == "noise" then
					-- Perlin-шум: случайная, но плавная тряска
					nx = math.noise(t, s.Seed, 0.5) * 2
					ny = math.noise(s.Seed, t, 2.5) * 2
					nz = math.noise(t, 4.5, s.Seed) * 2
				else
					-- Синусы с несоизмеримыми частотами и случайными фазами
					nx = math.sin(t + s.Seed)
					ny = math.sin(t * 1.31 + s.Seed * 2.1)
					nz = math.sin(t * 0.77 + s.Seed * 3.7)
				end
				px += nx * amp
				py += ny * amp
				pz += nz * amp * 0.35
				local rot = amp * 1.2 * s.Rotation -- градусы
				rx += ny * rot
				ry += nx * rot
				rz += nz * rot * 1.5
			end
		end

		local offset = CFrame.new(px, py, pz) * CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
		cam.CFrame = cam.CFrame * offset
		lastOffset = offset
	end

	local function bind()
		if bound then
			return
		end
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, step)
	end

	--- Shake(intensity, duration, options)
	---   intensity  - амплитуда в студах (0.1 слабо, 0.7 сильно, 1.4 взрыв)
	---   duration   - длительность в секундах
	---   options    - { Frequency=22, Rotation=1, Mode="sin"|"noise", Decay=2, FadeIn=0.04 }
	--- Работает всегда, независимо от переключателя модуля.
	function M.Shake(intensity, duration, options)
		options = options or {}
		active[#active + 1] = {
			Start = os.clock(),
			Intensity = intensity or 0.3,
			Duration = math.max(duration or 0.4, 0.05),
			Frequency = options.Frequency or 22,
			Rotation = options.Rotation or 1,
			Mode = options.Mode or "sin",
			Decay = options.Decay or 2,
			FadeIn = math.max(options.FadeIn or 0.04, 0.001),
			Seed = math.random() * 100,
		}
		bind()
	end

	function M.Stop()
		active = {}
	end

	-- Включение модуля = автоматическая тряска при получении урона (сила зависит от урона)
	function M.Enable()
		maid = Maid.new()
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			if not humanoid or not isAlive() then
				return
			end
			local last = humanoid.Health
			cmaid:Give(humanoid.HealthChanged:Connect(function(health)
				local delta = last - health
				last = health
				if delta > 0.5 then
					local ratio = math.clamp(delta / math.max(humanoid.MaxHealth, 1), 0, 1)
					M.Shake(math.clamp(0.18 + ratio * 2.4, 0.18, 1.6), 0.3 + ratio * 0.9, { Mode = "noise", Frequency = 26, Rotation = 1.2 })
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()


-- ----------------------------------------------------------------------------
-- 8.4 Atmosphere (теперь "Кино-свечение"): bloom + блюр на высокой скорости
-- ----------------------------------------------------------------------------
Modules.Atmosphere = (function()
	local M = {}
	local S = {}
	local maid
	local token = 0

	function M.Enable()
		token += 1
		maid = Maid.new()
		if not S.bloom or not S.bloom.Parent then
			S.bloom = Create("BloomEffect", { Name = "NN_Bloom", Intensity = 0, Size = 24, Threshold = 1.0, Parent = Lighting })
		end
		if not S.blur or not S.blur.Parent then
			S.blur = Create("BlurEffect", { Name = "NN_SpeedBlur", Size = 0, Parent = Lighting })
		end
		Tween(S.bloom, TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Intensity = Settings.GlowPower / 100 * 1.2, Size = 30 })
		maid:Give(RunService.Heartbeat:Connect(function(dt)
			local root = GetRoot()
			if not root or not S.blur or not S.blur.Parent then
				return
			end
			local target = math.clamp((root.AssemblyLinearVelocity.Magnitude - 26) / 50, 0, 1) * (Settings.BlurPower / 100 * 20)
			S.blur.Size += (target - S.blur.Size) * ExpAlpha(6, dt)
		end))
	end

	--- Мгновенно применяет силу свечения (вызывается слайдером)
	function M.Refresh()
		if S.bloom and S.bloom.Parent then
			Tween(S.bloom, TI.Fast, { Intensity = Settings.GlowPower / 100 * 1.2 })
		end
	end

	local function destroyAll()
		for _, key in ipairs({ "bloom", "blur" }) do
			if S[key] then
				S[key]:Destroy()
				S[key] = nil
			end
		end
	end

	function M.Disable()
		token += 1
		local mine = token
		if maid then
			maid:Clean()
			maid = nil
		end
		if S.bloom then
			local info = TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			Tween(S.bloom, info, { Intensity = 0 })
			if S.blur then
				Tween(S.blur, info, { Size = 0 })
			end
			task.delay(1.4, function()
				if token == mine then
					destroyAll()
				end
			end)
		end
	end

	function M.Destroy()
		token += 1
		if maid then
			maid:Clean()
			maid = nil
		end
		destroyAll()
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.5 Env: туман и цветокоррекция (есть пресеты и "Кастом." с выбором цвета)
-- ----------------------------------------------------------------------------
local Env = {}
local envState = {}

local function envLightingOrig()
	if not envState.lighting then
		envState.lighting = { FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor }
	end
	return envState.lighting
end

local function envAtmosphere()
	if envState.atmo and not envState.atmo.Parent then
		envState.atmo = nil
	end
	if not envState.atmo then
		local existing = Lighting:FindFirstChildOfClass("Atmosphere")
		if existing then
			envState.atmo = existing
			envState.owned = false
			envState.atmoOrig = {
				Density = existing.Density, Haze = existing.Haze, Offset = existing.Offset,
				Glare = existing.Glare, Color = existing.Color, Decay = existing.Decay,
			}
		else
			envState.atmo = Create("Atmosphere", {
				Name = "NN_Atmosphere", Density = 0, Haze = 0, Offset = 0.25, Glare = 0,
				Color = Color3.fromRGB(190, 186, 210), Decay = Color3.fromRGB(100, 95, 125), Parent = Lighting,
			})
			envState.owned = true
			envState.atmoOrig = { Density = 0, Haze = 0 }
		end
	end
	return envState.atmo
end

--- Параметры кастомного тумана по силе (1-100): ближе и плотнее при большем значении
local function customFog()
	local k = Settings.FogStrength / 100
	return { Start = Lerp(120, 0, k), End = Lerp(1600, 140, k), Density = 0.05 + k * 0.6, Haze = k * 4 }
end

function Env.SetFog(index)
	Settings.Fog = index
	local info = TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local orig = envLightingOrig()
	if index == 1 then
		Tween(Lighting, info, orig)
		if envState.atmo and envState.atmoOrig then
			Tween(envState.atmo, info, envState.atmoOrig)
			if envState.owned then
				local atmo = envState.atmo
				task.delay(1.4, function()
					if Settings.Fog == 1 and atmo.Parent then
						atmo:Destroy()
						if envState.atmo == atmo then
							envState.atmo = nil
						end
					end
				end)
			end
		end
		return
	end
	local mode = FOG_MODES[index]
	if mode.Custom then
		local c = customFog()
		mode = { Custom = true, Start = c.Start, End = c.End, Density = c.Density, Haze = c.Haze }
	end
	local color = mode.Custom and Settings.FogColor or mode.Color
	Tween(Lighting, info, { FogStart = mode.Start, FogEnd = mode.End, FogColor = color })
	Tween(envAtmosphere(), info, { Density = mode.Density, Haze = mode.Haze, Color = color })
end

--- Мгновенное обновление тумана (цвет и сила) при перетаскивании пикера/слайдера
function Env.LiveFog()
	if not FOG_MODES[Settings.Fog].Custom then
		return
	end
	local c = customFog()
	Lighting.FogColor = Settings.FogColor
	Lighting.FogStart = c.Start
	Lighting.FogEnd = c.End
	if envState.atmo then
		envState.atmo.Color = Settings.FogColor
		envState.atmo.Density = c.Density
		envState.atmo.Haze = c.Haze
	end
end

function Env.SetGrade(index)
	Settings.Grade = index
	local info = TweenInfo.new(1.0, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if not envState.cc or not envState.cc.Parent then
		envState.cc = Create("ColorCorrectionEffect", { Name = "NN_Grade", Parent = Lighting })
	end
	local cc = envState.cc
	local preset = GRADES[index]
	if index == 1 then
		Tween(cc, info, { Contrast = 0, Saturation = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) })
		task.delay(1.2, function()
			if Settings.Grade == 1 and cc.Parent then
				cc:Destroy()
				if envState.cc == cc then
					envState.cc = nil
				end
			end
		end)
	else
		local tint = preset.Custom and Settings.GradeTint or preset.Tint
		Tween(cc, info, { Contrast = preset.Contrast, Saturation = preset.Saturation, Brightness = preset.Brightness, TintColor = tint })
	end
end

function Env.LiveGrade()
	if GRADES[Settings.Grade].Custom and envState.cc then
		envState.cc.TintColor = Settings.GradeTint
	end
end

function Env.Destroy()
	if envState.lighting then
		pcall(function()
			Lighting.FogStart = envState.lighting.FogStart
			Lighting.FogEnd = envState.lighting.FogEnd
			Lighting.FogColor = envState.lighting.FogColor
		end)
	end
	if envState.cc then
		envState.cc:Destroy()
	end
	if envState.atmo then
		if envState.owned then
			envState.atmo:Destroy()
		elseif envState.atmoOrig then
			for key, value in pairs(envState.atmoOrig) do
				pcall(function()
					envState.atmo[key] = value
				end)
			end
		end
	end
	envState = {}
end

-- ----------------------------------------------------------------------------
-- 8.6 TimeCtl: фиксированное время суток (плавный переход, "Игровое" = не трогаем)
-- ----------------------------------------------------------------------------
local TimeCtl = {}

function TimeCtl.Set(index)
	Settings.Time = index
	if TimeCtl.connection then
		TimeCtl.connection:Disconnect()
		TimeCtl.connection = nil
	end
	local preset = TIME_PRESETS[index]
	if not preset.Clock then
		return
	end
	TimeCtl.connection = RunService.Heartbeat:Connect(function(dt)
		local cur = Lighting.ClockTime
		local diff = ((preset.Clock - cur + 12) % 24) - 12 -- кратчайший путь по кругу суток
		if math.abs(diff) < 0.01 then
			Lighting.ClockTime = preset.Clock
		else
			Lighting.ClockTime = (cur + diff * ExpAlpha(2.5, dt)) % 24
		end
	end)
end

function TimeCtl.Destroy()
	if TimeCtl.connection then
		TimeCtl.connection:Disconnect()
		TimeCtl.connection = nil
	end
end

-- ----------------------------------------------------------------------------
-- 8.7 Snow: крупный непрозрачный снег вокруг камеры (в помещении отключается)
-- ----------------------------------------------------------------------------
Modules.Snow = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		local anchor = Create("Part", {
			Name = "NN_Snow", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(140, 1, 140), Parent = FxFolder,
		})
		maid:Give(anchor)
		local emitter = Create("ParticleEmitter", {
			Name = "Snow",
			Texture = CONFIG.SnowTexture,
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
			LightEmission = 0.35,
			LightInfluence = 0.2,
			Size = NS({ NSK(0, 0.8, 0.3), NSK(1, 0.9, 0.3) }), -- крупные хлопья с разбросом размера
			Transparency = NS({ NSK(0, 1), NSK(0.05, 0.05), NSK(0.9, 0.05), NSK(1, 1) }), -- почти непрозрачные
			Lifetime = NumberRange.new(6, 8),
			Rate = SNOW_LEVELS[Settings.SnowLevel].Rate,
			Speed = NumberRange.new(9, 14),
			SpreadAngle = Vector2.new(12, 12),
			EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(3, 0, 1.5),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-40, 40),
			LockedToPart = false,
			Parent = anchor,
		})

		local indoorTimer = 0
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			local cam = GetCamera()
			if not cam then
				return
			end
			local camPos = cam.CFrame.Position
			anchor.CFrame = CFrame.new(camPos + Vector3.new(0, 40, 0))
			indoorTimer += dt
			if indoorTimer > 0.3 then
				indoorTimer = 0
				-- Над камерой есть крыша: снег не идёт
				local roof = Raycast(camPos, Vector3.new(0, 70, 0), LocalPlayer.Character, true)
				emitter.Enabled = roof == nil
				local t = os.clock() * 0.1
				emitter.Acceleration = Vector3.new(math.noise(t, 0.5) * 8, 0, math.noise(0.5, t) * 6)
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.8 Fireflies: светлячки вокруг игрока (цвет и размер настраиваются)
-- ----------------------------------------------------------------------------
Modules.Fireflies = (function()
	local M = {}
	local maid, emitter

	--- Применяет цвет и размер из настроек (вызывается и слайдером, и пикером цвета)
	function M.Refresh()
		if not emitter or not emitter.Parent then
			return
		end
		local c = Settings.FireflyColor
		emitter.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.25), c)
		local s = Settings.FireflySize / 100 * 1.1
		emitter.Size = NS({ NSK(0, 0), NSK(0.2, s), NSK(0.8, s), NSK(1, 0) })
	end

	function M.Enable()
		maid = Maid.new()
		local anchor = Create("Part", {
			Name = "NN_Fireflies", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(70, 16, 70), Parent = FxFolder,
		})
		maid:Give(anchor)
		emitter = Create("ParticleEmitter", {
			Name = "Fireflies",
			LightEmission = 1, LightInfluence = 0,
			Transparency = NS({ NSK(0, 1), NSK(0.2, 0.1), NSK(0.8, 0.1), NSK(1, 1) }),
			Lifetime = NumberRange.new(6, 9), Rate = 14, Speed = NumberRange.new(0.3, 1.1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.2, 0), Drag = 0.5,
			LockedToPart = false, Parent = anchor,
		})
		M.Refresh()
		maid:Give(RunService.RenderStepped:Connect(function()
			local cam = GetCamera()
			if cam then
				anchor.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, -3, 0))
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		emitter = nil
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.9 Fov: управление полем зрения (значение задаётся слайдером)
-- ----------------------------------------------------------------------------
Modules.Fov = (function()
	local M = {}
	local BIND = "NNProject_Fov"
	local bound = false
	local original = 70

	function M.Enable()
		local cam = GetCamera()
		original = cam and cam.FieldOfView or 70
		if bound then
			return
		end
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 2, function(dt)
			if IsEnabled("ForceThird") then
				return
			end
			local c = GetCamera()
			if c then
				c.FieldOfView += (Settings.Fov - c.FieldOfView) * ExpAlpha(10, dt)
			end
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		local cam = GetCamera()
		if cam then
			Tween(cam, TI.Slow, { FieldOfView = original })
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.10 Target: таргет-эффект на игроке (и на ботах/Rig) в прицеле курсора или центра экрана.
-- Выбор цели "с допуском": берётся ближайшая к указателю фигура в радиусе, затем проверяется
-- прямая видимость лучом - сквозь стены цель не определяется.
-- ----------------------------------------------------------------------------
local Target = { AuraEnabled = false, InfoEnabled = false, RigsEnabled = false, Running = false, Current = nil, Char = nil, Auras = {} }

do
	local maid, ui
	local loseTimer, step = 0, 0
	local hpSmooth = 1
	local rigs = {} -- [Humanoid] = true: все гуманоиды карты (боты и обычные Rig)

	-- ---- панель информации (сверху по центру, под ватермаркой)
	local function ensureUi()
		if ui then
			return ui
		end
		local panel = Make("CanvasGroup", {
			Name = "TargetInfo", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -100),
			Size = UDim2.fromOffset(250, 76), GroupTransparency = 1, BorderSizePixel = 0,
			Skin = { BackgroundColor3 = "Background" }, Parent = ScreenGui,
		}, { Corner(UDim.new(0, 14)), Make("UIStroke", { Thickness = 1, Transparency = 0.3, Skin = { Color = "Stroke" } }) })
		local avatar = Make("ImageLabel", {
			Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(56, 56), BorderSizePixel = 0,
			Skin = { BackgroundColor3 = "Panel" }, Parent = panel,
		}, { Corner(UDim.new(0, 10)) })
		local letter = Make("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 26,
			Text = "?", Skin = { TextColor3 = "AccentSoft" }, Parent = avatar,
		})
		local nameLabel = Create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -86, 0, 20),
			Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = THEME.Text, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = "", Parent = panel,
		})
		local userLabel = Make("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(76, 28), Size = UDim2.new(1, -86, 0, 16),
			Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = "", Skin = { TextColor3 = "Muted" }, Parent = panel,
		})
		local hpLabel = Make("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(76, 44), Size = UDim2.new(1, -86, 0, 14),
			Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			Text = "", Skin = { TextColor3 = "AccentSoft" }, Parent = panel,
		})
		local track = Make("Frame", {
			Position = UDim2.fromOffset(76, 62), Size = UDim2.new(1, -86, 0, 6), BorderSizePixel = 0,
			Skin = { BackgroundColor3 = "Panel" }, Parent = panel,
		}, { Corner(UDim.new(1, 0)) })
		local fill = Make("Frame", {
			Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Skin = { BackgroundColor3 = "SwitchOn" }, Parent = track,
		}, { Corner(UDim.new(1, 0)) })
		ui = { Panel = panel, Avatar = avatar, Letter = letter, Name = nameLabel, User = userLabel, Hp = hpLabel, Fill = fill }
		return ui
	end

	local function showPanel(cand)
		local u = ensureUi()
		if cand.Player then
			u.Name.Text = cand.Player.DisplayName
			u.User.Text = "@" .. cand.Player.Name
			u.Avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=100&h=100", cand.Player.UserId)
			u.Letter.Visible = false
		else
			local shown = cand.Humanoid.DisplayName ~= "" and cand.Humanoid.DisplayName or cand.Model.Name
			u.Name.Text = shown
			u.User.Text = T("Бот / Rig: ") .. cand.Model.Name
			u.Avatar.Image = ""
			u.Letter.Text = string.upper(string.sub(shown, 1, 1))
			u.Letter.Visible = true
		end
		Tween(u.Panel, TI.Medium, { Position = UDim2.new(0.5, 0, 0, 60), GroupTransparency = 0 })
	end

	local function hidePanel()
		if ui then
			Tween(ui.Panel, TI.In, { Position = UDim2.new(0.5, 0, 0, -100), GroupTransparency = 1 })
		end
	end

	-- ---- аура: дуги (полумесяцы с лентами) и/или кольца, бегущие от ног к голове
	local function buildAura(root)
		local aura = { Maid = Maid.new(), Appear = 0, Goal = 1, Arcs = {}, Rings = {}, Swarm = {}, Root = root }
		local folder = Create("Folder", { Name = "NN_TargetAura", Parent = FxFolder })
		aura.Maid:Give(folder)
		local style = Settings.TargetStyle
		if style == 1 or style == 3 then
			for i = 1, 4 do
				local part = Create("Part", {
					Name = "Arc" .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
					CastShadow = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Parent = folder,
				})
				local a0 = Create("Attachment", { Position = Vector3.new(0, 0.45, 0), Parent = part })
				local a1 = Create("Attachment", { Position = Vector3.new(0, -0.45, 0), Parent = part })
				local trail = Create("Trail", {
					Attachment0 = a0, Attachment1 = a1, Lifetime = 0.55, MinLength = 0.02, FaceCamera = true,
					LightEmission = 1, LightInfluence = 0, Color = Palette.Sequence(),
					Transparency = NS({ NSK(0, 0.1), NSK(1, 1) }),
					WidthScale = NS({ NSK(0, 1), NSK(0.6, 0.7), NSK(1, 0) }), Parent = part,
				})
				aura.Arcs[i] = { Part = part, Trail = trail, Phase = (i - 1) * math.pi / 2, Height = ({ 1.2, -0.2, 0.6, -0.9 })[i] }
			end
		end
		if style == 2 or style == 3 then
			for i = 1, 2 do
				local part = Create("Part", {
					Name = "Ring" .. i, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
					CastShadow = false, Transparency = 1, Size = Vector3.new(4, 0.05, 4), Parent = folder,
				})
				local strokes = {}
				for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
					local sg = Create("SurfaceGui", {
						Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
						CanvasSize = Vector2.new(256, 256), LightInfluence = 0, Parent = part,
					})
					local stroke = Create("UIStroke", { Thickness = 9, Transparency = 1 })
					Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sg }, { Corner(UDim.new(1, 0)), stroke })
					strokes[#strokes + 1] = stroke
				end
				aura.Rings[i] = { Part = part, Strokes = strokes, Phase = (i - 1) * math.pi }
			end
		end

		if style == 4 then
			-- рой: яркие искры с короткими полосами летают вокруг цели по плавным хаотичным траекториям
			for i = 1, 18 do
				local part = Create("Part", {
					Name = "Spark" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.16, 0.16, 0.16), Material = Enum.Material.Neon,
					Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = folder,
				})
				local a0 = Create("Attachment", { Position = Vector3.new(0, 0.06, 0), Parent = part })
				local a1 = Create("Attachment", { Position = Vector3.new(0, -0.06, 0), Parent = part })
				local trail = Create("Trail", {
					Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35, MinLength = 0.02, FaceCamera = true,
					LightEmission = 1, LightInfluence = 0, Transparency = NS({ NSK(0, 0), NSK(1, 1) }),
					WidthScale = NS({ NSK(0, 1), NSK(1, 0) }), Parent = part,
				})
				aura.Swarm[i] = {
					Part = part, Trail = trail, Seed = math.random() * 100, Speed = 1.2 + math.random() * 1.8,
					Radius = 1.4 + math.random() * 1.8,
				}
			end
		end

		function aura.Colors()
			local A, B = Palette.GetColors()
			for _, arc in ipairs(aura.Arcs) do
				arc.Trail.Color = Palette.Sequence()
			end
			for i, ring in ipairs(aura.Rings) do
				for _, stroke in ipairs(ring.Strokes) do
					stroke.Color = (i == 1) and A or B
				end
			end
			for i, spark in ipairs(aura.Swarm) do
				local c = (i % 2 == 0) and A or B
				spark.Part.Color = c
				spark.Trail.Color = ColorSequence.new(c, (i % 2 == 0) and B or A)
			end
		end
		aura.Colors()

		function aura.Update(dt, t)
			aura.Appear += (aura.Goal - aura.Appear) * ExpAlpha(14, dt)
			local ap = aura.Appear
			local center = root.Position
			for _, arc in ipairs(aura.Arcs) do
				local theta = t * 2.4 + arc.Phase
				local r = 2.5 * ap
				arc.Part.CFrame = CFrame.new(center + Vector3.new(math.cos(theta) * r, arc.Height + math.sin(t * 1.7 + arc.Phase) * 0.25, math.sin(theta) * r))
				arc.Trail.Enabled = ap > 0.05
			end
			for _, ring in ipairs(aura.Rings) do
				local s = 0.5 + 0.5 * math.sin(t * 1.4 + ring.Phase)
				s = s * s * (3 - 2 * s)
				local size = math.max(4.2 * ap * (0.88 + 0.12 * math.sin(t * 3 + ring.Phase)), 0.1)
				ring.Part.Size = Vector3.new(size, 0.05, size)
				ring.Part.CFrame = CFrame.new(center.X, center.Y - 3 + s * 5.4, center.Z)
				for _, stroke in ipairs(ring.Strokes) do
					stroke.Transparency = 1 - ap * 0.9
				end
			end
			for _, spark in ipairs(aura.Swarm) do
				local tt = t * spark.Speed + spark.Seed
				local r = spark.Radius * ap
				spark.Part.CFrame = CFrame.new(center + Vector3.new(
					math.cos(tt) * r + math.sin(tt * 1.7) * 0.6 * ap,
					math.sin(tt * 1.3) * 2.0 * ap + 0.2,
					math.sin(tt * 0.9 + 1) * r
				))
				spark.Trail.Enabled = ap > 0.05
			end
		end

		aura.Maid:Give(Palette.Changed.Event:Connect(aura.Colors))
		return aura
	end

	local function releaseTarget()
		if Target.Current then
			for _, aura in ipairs(Target.Auras) do
				aura.Goal = 0
			end
			hidePanel()
			Target.Current = nil
		end
	end

	local function applyTarget(cand)
		releaseTarget()
		Target.Current = cand
		Target.Char = cand.Model
		if Target.AuraEnabled then
			Target.Auras[#Target.Auras + 1] = buildAura(cand.Root)
		end
		if Target.InfoEnabled then
			showPanel(cand)
		end
	end

	-- ---- поиск цели
	local function watchRigs()
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("Humanoid") then
				rigs[d] = true
			end
		end
		maid:Give(Workspace.DescendantAdded:Connect(function(d)
			if d:IsA("Humanoid") then
				rigs[d] = true
			end
		end))
		maid:Give(Workspace.DescendantRemoving:Connect(function(d)
			if d:IsA("Humanoid") then
				rigs[d] = nil
			end
		end))
	end

	local function gather()
		local list = {}
		local own = LocalPlayer.Character
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p.Character
			if p ~= LocalPlayer and c then
				local hum, root = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
				if hum and root and hum.Health > 0 then
					list[#list + 1] = { Model = c, Player = p, Humanoid = hum, Root = root }
				end
			end
		end
		if Target.RigsEnabled then
			for hum in pairs(rigs) do
				local model = hum.Parent
				if model and model:IsA("Model") and model ~= own and hum.Health > 0 and not Players:GetPlayerFromCharacter(model) then
					local root = model:FindFirstChild("HumanoidRootPart")
					if root then
						list[#list + 1] = { Model = model, Humanoid = hum, Root = root }
					end
				end
			end
		end
		return list
	end

	local function visible(cam, cand, point)
		local origin = cam.CFrame.Position
		local ignore = { FxFolder }
		if LocalPlayer.Character then
			ignore[2] = LocalPlayer.Character
		end
		for _ = 1, 4 do
			rayParams.FilterDescendantsInstances = ignore
			rayParams.RespectCanCollide = false
			local result = Workspace:Raycast(origin, point - origin, rayParams)
			if not result then
				return true
			end
			if result.Instance:IsDescendantOf(cand.Model) then
				return true
			end
			if result.Instance.Transparency >= 0.95 then
				ignore[#ignore + 1] = result.Instance -- невидимая деталь: смотрим сквозь неё
			else
				return false
			end
		end
		return false
	end

	local function detect()
		local cam = GetCamera()
		if not cam then
			return nil
		end
		local vp = cam.ViewportSize
		local pointer = vp / 2 -- прицел таргета всегда в центре экрана (на ПК и на телефоне)
		-- радиус зоны = доля от половины высоты экрана (настраивается кружком в калибровке)
		local radius = vp.Y / 2 * Settings.TargetFov / 100

		local camPos = cam.CFrame.Position
		local scored = {}
		for _, cand in ipairs(gather()) do
			local rp = cand.Root.Position
			if (rp - camPos).Magnitude <= Settings.TargetRange then
				local bestDist, bestPoint = math.huge, rp
				for _, offset in ipairs({ 0, 2.4, -2.4 }) do
					local p = rp + Vector3.new(0, offset, 0)
					local sp = cam:WorldToViewportPoint(p)
					if sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - pointer).Magnitude
						if d < bestDist then
							bestDist, bestPoint = d, p
						end
					end
				end
				-- текущая цель "липкая": ей проще удержаться в прицеле
				if Target.Current and Target.Current.Model == cand.Model then
					bestDist *= 0.65
				end
				if bestDist <= radius then
					cand.Point = bestPoint
					cand.Score = bestDist
					scored[#scored + 1] = cand
				end
			end
		end
		table.sort(scored, function(a, b)
			return a.Score < b.Score
		end)
		for i = 1, math.min(#scored, 3) do
			if visible(cam, scored[i], scored[i].Point) then
				return scored[i]
			end
		end
		return nil
	end

	function Target.Start()
		if Target.Running then
			return
		end
		Target.Running = true
		maid = Maid.new()
		watchRigs()
		maid:Give(RunService.Heartbeat:Connect(function(dt)
			step += dt
			if step < 0.033 then
				return
			end
			local elapsed = step
			step = 0
			local cand = detect()
			if cand then
				loseTimer = 0
				if not Target.Current or cand.Model ~= Target.Current.Model then
					applyTarget(cand)
				end
			else
				loseTimer += elapsed
				if loseTimer > 0.12 then
					releaseTarget()
				end
			end
			if Target.Current and not Target.Current.Model.Parent then
				releaseTarget()
			end
		end))
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			local t = os.clock()
			for i = #Target.Auras, 1, -1 do
				local aura = Target.Auras[i]
				if aura.Root.Parent then
					aura.Update(dt, t)
				else
					aura.Goal = 0
				end
				if aura.Goal == 0 and aura.Appear < 0.03 then
					aura.Maid:Clean()
					table.remove(Target.Auras, i)
				end
			end
			local cur = Target.Current
			if cur and ui and Target.InfoEnabled and cur.Humanoid.Parent then
				local hum = cur.Humanoid
				local ratio = hum.MaxHealth > 0 and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
				hpSmooth += (ratio - hpSmooth) * ExpAlpha(12, dt)
				ui.Fill.Size = UDim2.fromScale(hpSmooth, 1)
				ui.Fill.BackgroundColor3 = ratio < CONFIG.LowHpThreshold and THEME.Error or THEME.SwitchOn
				ui.Hp.Text = string.format("HP: %d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5))
			end
		end))
	end

	--- Перестроить эффекты для текущей цели (после смены флагов или стиля)
	function Target.Refresh()
		local cand = Target.Current
		if not cand or not cand.Model.Parent then
			return
		end
		applyTarget(cand)
	end

	function Target.StopIfIdle()
		if Target.AuraEnabled or Target.InfoEnabled or not Target.Running then
			return
		end
		Target.Running = false
		releaseTarget()
		for _, aura in ipairs(Target.Auras) do
			aura.Maid:Clean()
		end
		Target.Auras = {}
		rigs = {}
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	function Target.Destroy()
		Target.AuraEnabled, Target.InfoEnabled = false, false
		Target.StopIfIdle()
		if ui then
			ui.Panel:Destroy()
			ui = nil
		end
	end
end

Modules.TargetAura = {
	Enable = function()
		Target.AuraEnabled = true
		Target.Start()
		Target.Refresh()
	end,
	Disable = function()
		Target.AuraEnabled = false
		Target.Refresh()
		Target.StopIfIdle()
	end,
}

Modules.TargetInfo = {
	Enable = function()
		Target.InfoEnabled = true
		Target.Start()
		Target.Refresh()
	end,
	Disable = function()
		Target.InfoEnabled = false
		Target.Refresh()
		Target.StopIfIdle()
	end,
}

--- Включает поддержку ботов и обычных Rig (нужен гуманоид и HumanoidRootPart)
Modules.TargetRigs = {
	Enable = function()
		Target.RigsEnabled = true
	end,
	Disable = function()
		Target.RigsEnabled = false
	end,
}

-- ----------------------------------------------------------------------------
-- 8.11 DeathFX: эффекты смерти (молния + разрыв, распад на частицы) для себя и других игроков
-- ----------------------------------------------------------------------------
local DeathFx = {}

do
	local LIGHTNING_TIME, SOUND_TIME = 1.5, 1.0

	local function bodyParts(char)
		local parts, decals = {}, {}
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				parts[#parts + 1] = d
			elseif d:IsA("Decal") then
				decals[#decals + 1] = d
			end
		end
		return parts, decals
	end

	--- Локальное растворение тела. delays[part] - задержка старта (для "распада" по частям)
	local function dissolve(parts, decals, duration, delays, restoreAfter)
		local start = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local elapsed = os.clock() - start
			local done = true
			for _, p in ipairs(parts) do
				if p.Parent then
					local d = delays and delays[p] or 0
					local a = math.clamp((elapsed - d) / duration, 0, 1)
					p.LocalTransparencyModifier = a
					if a < 1 then
						done = false
					end
				end
			end
			for _, d in ipairs(decals) do
				if d.Parent then
					pcall(function()
						d.LocalTransparencyModifier = math.clamp(elapsed / duration, 0, 1)
					end)
				end
			end
			if done and elapsed > duration then
				conn:Disconnect()
			end
		end)
		if restoreAfter then
			task.delay(restoreAfter, function()
				conn:Disconnect()
				for _, p in ipairs(parts) do
					if p.Parent then
						p.LocalTransparencyModifier = 0
					end
				end
				for _, d in ipairs(decals) do
					if d.Parent then
						pcall(function()
							d.LocalTransparencyModifier = 0
						end)
					end
				end
			end)
		end
	end

	-- ---- молния (белая сердцевина + цветное свечение, ветвление, мерцание)
	function DeathFx.Strike(position)
		local A = Palette.GetColors()
		local top = position + Vector3.new(math.random(-6, 6), 70, math.random(-6, 6))
		local holder = Create("Part", {
			Name = "NN_Lightning", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(position), Parent = FxFolder,
		})
		local beams = {}
		local function bolt(from, to, segments, width, roughness)
			local points = { from }
			for i = 1, segments - 1 do
				local a = i / segments
				local jitter = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * roughness * (1 - a * 0.6)
				points[#points + 1] = from + (to - from) * a + jitter
			end
			points[#points + 1] = to
			local atts = {}
			for i, p in ipairs(points) do
				atts[i] = Create("Attachment", { Parent = holder })
				atts[i].WorldPosition = p
			end
			for i = 1, #atts - 1 do
				beams[#beams + 1] = { Base = 0, Beam = Create("Beam", {
					Attachment0 = atts[i], Attachment1 = atts[i + 1], Width0 = width, Width1 = width, Segments = 1,
					LightEmission = 1, LightInfluence = 0, FaceCamera = true, Color = ColorSequence.new(Color3.new(1, 1, 1)), Parent = holder,
				}) }
				beams[#beams + 1] = { Base = 0.55, Beam = Create("Beam", {
					Attachment0 = atts[i], Attachment1 = atts[i + 1], Width0 = width * 4, Width1 = width * 4, Segments = 1,
					LightEmission = 1, LightInfluence = 0, FaceCamera = true, Color = ColorSequence.new(A), Parent = holder,
				}) }
			end
			return points
		end
		local main = bolt(top, position, 14, 0.45, 9)
		for _ = 1, 3 do
			local origin = main[math.random(3, #main - 3)]
			local dir = Vector3.new(math.random(-10, 10), -math.random(8, 16), math.random(-10, 10))
			bolt(origin, origin + dir, 5, 0.25, 4)
		end
		local light = Create("PointLight", { Range = 45, Brightness = 10, Color = A:Lerp(Color3.new(1, 1, 1), 0.5), Parent = holder })
		Modules.HitFX.Burst(position, Vector3.yAxis, 1.6)

		local cam = GetCamera()
		local dist = cam and (cam.CFrame.Position - position).Magnitude or 999
		Sfx.PlayTimed("Lightning", math.clamp(1.1 - dist / 220, 0.25, 1), SOUND_TIME, 0.03, 0.25)
		if dist < 80 then
			Modules.ScreenShake.Shake(math.clamp(1.2 - dist / 80, 0.2, 1), 0.6, { Mode = "noise", Frequency = 30 })
		end

		local start = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local t = (os.clock() - start) / LIGHTNING_TIME
			if t >= 1 or not holder.Parent then
				conn:Disconnect()
				holder:Destroy()
				return
			end
			local flicker = (math.random() < 0.35) and 0.65 or 0
			local fade = t ^ 2.2
			for _, item in ipairs(beams) do
				item.Beam.Transparency = NS(math.clamp(item.Base + fade + flicker, 0, 1))
			end
			light.Brightness = 10 * (1 - t) * (flicker > 0 and 0.4 or 1)
		end)
	end

	-- ---- разрыв на частицы (текстура из CONFIG.DeathParticleTexture)
	function DeathFx.Shatter(char, rootCF)
		local parts, decals = bodyParts(char)
		for _, part in ipairs(parts) do
			local s = part.Size
			local volume = s.X * s.Y * s.Z
			local e = Create("ParticleEmitter", {
				Rate = 0, Texture = CONFIG.DeathParticleTexture, Color = ColorSequence.new(Color3.new(1, 1, 1)),
				Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(6, 22), SpreadAngle = Vector2.new(180, 180),
				Drag = 1.2, Acceleration = Vector3.new(0, -18, 0), LightEmission = 0.6, LightInfluence = 0,
				Size = NS({ NSK(0, 1.1), NSK(1, 0) }), Transparency = NS({ NSK(0, 0), NSK(0.7, 0.3), NSK(1, 1) }),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Parent = part,
			})
			e:Emit(math.clamp(math.floor(volume * 4), 4, 28))
			local sparkle = Create("ParticleEmitter", {
				Rate = 0, Color = Palette.Sequence(), Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(8, 26),
				SpreadAngle = Vector2.new(180, 180), Drag = 1.5, Acceleration = Vector3.new(0, -12, 0),
				LightEmission = 1, LightInfluence = 0, Size = NS({ NSK(0, 0.5), NSK(1, 0) }),
				Transparency = NS({ NSK(0, 0), NSK(1, 1) }), Parent = part,
			})
			sparkle:Emit(math.clamp(math.floor(volume * 2), 2, 14))
			Debris:AddItem(e, 2.5)
			Debris:AddItem(sparkle, 2.5)
		end
		local cloud = Create("Part", {
			Name = "NN_DeathCloud", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(3, 5.5, 1.6), CFrame = rootCF, Parent = FxFolder,
		})
		local ce = Create("ParticleEmitter", {
			Rate = 0, Texture = CONFIG.DeathParticleTexture, Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(5, 20),
			SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = Vector3.new(0, -16, 0),
			Size = NS({ NSK(0, 1.2), NSK(1, 0) }), Transparency = NS({ NSK(0, 0), NSK(0.7, 0.3), NSK(1, 1) }),
			LightEmission = 0.6, LightInfluence = 0, Parent = cloud,
		})
		ce:Emit(50)
		Debris:AddItem(cloud, 3)
		dissolve(parts, decals, 0.35, nil, nil)
	end

	-- ---- распад на частицы без молнии: основа - 3D-взрыв удара, тело рассыпается по частям
	function DeathFx.Decay(char, rootCF, restoreAfter)
		local position = rootCF.Position
		Sfx.PlayTimed("Disintegrate", 0.9, 2.0, 0.05, 0.4)
		Modules.HitFX.Burst(position, Vector3.yAxis, 1.3)

		local parts, decals = bodyParts(char)
		local delays = {}
		for _, part in ipairs(parts) do
			delays[part] = math.random() * 0.5
			local s = part.Size
			local volume = s.X * s.Y * s.Z
			local dust = Create("ParticleEmitter", {
				Rate = 0, Color = Palette.Sequence(), Lifetime = NumberRange.new(0.9, 1.6), Speed = NumberRange.new(2, 9),
				SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 6, 0), -- частицы уплывают вверх
				LightEmission = 1, LightInfluence = 0, Size = NS({ NSK(0, 0.45), NSK(1, 0) }),
				Transparency = NS({ NSK(0, 0), NSK(0.6, 0.2), NSK(1, 1) }),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Parent = part,
			})
			-- эмиссия растянута во времени вместе с растворением части
			task.delay(delays[part], function()
				if dust.Parent then
					dust:Emit(math.clamp(math.floor(volume * 6), 5, 36))
				end
			end)
			Debris:AddItem(dust, 3)
		end
		dissolve(parts, decals, 0.5, delays, restoreAfter)
	end
end

local function makeDeathModule(handler)
	local M = {}
	local maid

	local function shouldPlay(player)
		local mode = Settings.DeathTargets
		if mode == 2 then
			return player == LocalPlayer
		elseif mode == 3 then
			return player ~= LocalPlayer
		end
		return true
	end

	local function hookCharacter(player, char, cmaid)
		local humanoid = char:WaitForChild("Humanoid", 10)
		if not humanoid then
			return
		end
		local fired = false
		local function onDeath()
			if fired or not shouldPlay(player) then
				return
			end
			fired = true
			-- позиция берётся по корню рига (HumanoidRootPart / Humanoid.RootPart)
			local root = humanoid.RootPart or char:FindFirstChild("HumanoidRootPart")
			local cf = root and root.CFrame or CFrame.new(char:GetPivot().Position)
			handler(char, cf)
		end
		cmaid:Give(humanoid.Died:Connect(onDeath))
		cmaid:Give(humanoid.HealthChanged:Connect(function(health)
			if health <= 0 then
				onDeath()
			end
		end))
	end

	local function hookPlayer(player)
		local pmaid = Maid.new()
		maid:Give(pmaid)
		local cmaid = Maid.new()
		pmaid:Give(cmaid)
		local function attach(char)
			cmaid:Clean()
			task.spawn(hookCharacter, player, char, cmaid)
		end
		if player.Character then
			attach(player.Character)
		end
		pmaid:Give(player.CharacterAdded:Connect(attach))
	end

	function M.Enable()
		maid = Maid.new()
		for _, player in ipairs(Players:GetPlayers()) do
			hookPlayer(player)
		end
		maid:Give(Players.PlayerAdded:Connect(hookPlayer))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end

Modules.DeathFX = makeDeathModule(function(char, cf)
	DeathFx.Strike(cf.Position)
	DeathFx.Shatter(char, cf)
end)

Modules.DeathDecay = makeDeathModule(function(char, cf)
	DeathFx.Decay(char, cf, nil)
end)

function DeathFx.TestLightning()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		DeathFx.Strike(root.Position + root.CFrame.LookVector * 12)
	end
end

function DeathFx.TestDecay()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		DeathFx.Decay(char, root.CFrame, 2.6) -- на тесте тело возвращается через 2.6 с
	end
end

-- ----------------------------------------------------------------------------
-- 8.11b AntiFling: защита от выбрасывания за карту (коллизии с чужими + гашение импульса)
-- ----------------------------------------------------------------------------
Modules.AntiFling = (function()
	local M = {}
	local maid
	local cache, changed = {}, {}

	local function track(player)
		local function attach(char)
			local list = {}
			cache[char] = list
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					list[#list + 1] = d
				end
			end
			maid:Give(char.DescendantAdded:Connect(function(d)
				if d:IsA("BasePart") then
					list[#list + 1] = d
				end
			end))
		end
		if player.Character then
			attach(player.Character)
		end
		maid:Give(player.CharacterAdded:Connect(attach))
		maid:Give(player.CharacterRemoving:Connect(function(char)
			cache[char] = nil
		end))
	end

	function M.Enable()
		maid = Maid.new()
		cache, changed = {}, {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				track(player)
			end
		end
		maid:Give(Players.PlayerAdded:Connect(function(player)
			if player ~= LocalPlayer then
				track(player)
			end
		end))

		-- 1) локально отключаем столкновения с телами других игроков
		maid:Give(RunService.Stepped:Connect(function()
			for _, list in pairs(cache) do
				for i = #list, 1, -1 do
					local p = list[i]
					if p.Parent then
						if p.CanCollide then
							p.CanCollide = false
							changed[p] = true
						end
					else
						table.remove(list, i)
					end
				end
			end
		end))

		-- 2) гасим аномальный импульс на своём персонаже и возвращаем на последнюю безопасную точку
		BindCharacter(maid, function(char, cmaid, isAlive)
			local humanoid = char:WaitForChild("Humanoid", 10)
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if not humanoid or not root or not isAlive() then
				return
			end
			local lastSafe = root.CFrame
			local flungUntil, lastWarn = 0, 0
			cmaid:Give(RunService.Heartbeat:Connect(function()
				if humanoid.Health <= 0 or not root.Parent then
					return
				end
				local now = os.clock()
				local vel, ang = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
				if humanoid.FloorMaterial ~= Enum.Material.Air and vel.Magnitude < 40 and ang.Magnitude < 20 then
					lastSafe = root.CFrame
				end
				if vel.Magnitude > CONFIG.AntiFlingSpeed or ang.Magnitude > CONFIG.AntiFlingSpin then
					root.AssemblyLinearVelocity = Vector3.zero
					root.AssemblyAngularVelocity = Vector3.zero
					flungUntil = now + 2
					if now - lastWarn > 4 then
						lastWarn = now
						Notify.Info(T("Опасный импульс погашен."), "Anti Fling", 3, true)
					end
				end
				if now < flungUntil then
					local outside = root.Position.Y < Workspace.FallenPartsDestroyHeight + 40
						or (root.Position - lastSafe.Position).Magnitude > 350
					if outside then
						root.AssemblyLinearVelocity = Vector3.zero
						root.AssemblyAngularVelocity = Vector3.zero
						root.CFrame = lastSafe + Vector3.new(0, 3, 0)
						flungUntil = 0
					end
				end
			end))
		end)
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		for p in pairs(changed) do
			if p.Parent then
				p.CanCollide = true
			end
		end
		cache, changed = {}, {}
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11c Rain: тихий быстрый дождь со звуком (в помещении звук тише, капли не идут)
-- ----------------------------------------------------------------------------
Modules.Rain = (function()
	local M = {}
	local maid, sound

	function M.Enable()
		maid = Maid.new()
		local anchor = Create("Part", {
			Name = "NN_Rain", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			Transparency = 1, Size = Vector3.new(110, 1, 110), Parent = FxFolder,
		})
		maid:Give(anchor)
		local emitter = Create("ParticleEmitter", {
			Name = "Rain",
			Texture = CONFIG.RainTexture,
			Color = ColorSequence.new(Color3.fromRGB(190, 210, 240)),
			LightEmission = 0.15,
			LightInfluence = 0.4,
			Orientation = Enum.ParticleOrientation.VelocityParallel, -- капля вытянута вдоль падения
			Size = NS({ NSK(0, 0.22, 0.06), NSK(1, 0.22, 0.06) }),
			Squash = NS(CONFIG.RainSquash),
			Transparency = NS({ NSK(0, 1), NSK(0.08, 0.55), NSK(0.9, 0.55), NSK(1, 1) }), -- тонкий, спокойный дождь
			Lifetime = NumberRange.new(0.9, 1.1),
			Rate = 520,
			Speed = NumberRange.new(70, 85), -- быстрые капли
			SpreadAngle = Vector2.new(1, 1),
			EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(-4, 0, 0),
			LockedToPart = false,
			Parent = anchor,
		})

		-- зацикленный тихий звук с плавным появлением
		sound = Create("Sound", {
			Name = "NN_RainLoop", SoundId = "rbxassetid://" .. tostring(SOUND_IDS.Rain), Looped = true, Volume = 0, Parent = SoundService,
		})
		sound:Play()
		local mine = sound
		Tween(mine, TI.Slow, { Volume = 0.22 })

		local timer = 0
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			local cam = GetCamera()
			if not cam then
				return
			end
			local camPos = cam.CFrame.Position
			anchor.CFrame = CFrame.new(camPos + Vector3.new(0, 40, 0))
			timer += dt
			if timer > 0.3 then
				timer = 0
				local roof = Raycast(camPos, Vector3.new(0, 70, 0), LocalPlayer.Character, true)
				emitter.Enabled = roof == nil
				if mine.Parent then
					Tween(mine, TI.Medium, { Volume = roof and 0.08 or 0.22 }) -- под крышей звук тише
				end
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
		if sound then
			local s = sound
			sound = nil
			Tween(s, TI.Medium, { Volume = 0 })
			Debris:AddItem(s, 0.8)
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11d Potato: режим картошки - локально убирает текстуры и тени для оптимизации.
-- Не сохраняется в конфигах. Всё возвращается при выключении.
-- ----------------------------------------------------------------------------
Modules.Potato = (function()
	local M = {}
	local maid
	local token = 0
	local saved = setmetatable({}, { __mode = "k" })
	local envSaved = {}

	local function strip(inst)
		if inst:IsDescendantOf(FxFolder) then
			return -- наши эффекты не трогаем
		end
		pcall(function()
			if inst:IsA("BasePart") then
				local s = saved[inst]
				if not s then
					s = { Material = inst.Material, Reflectance = inst.Reflectance, CastShadow = inst.CastShadow }
					saved[inst] = s
				end
				inst.Material = Enum.Material.SmoothPlastic
				inst.Reflectance = 0
				inst.CastShadow = false
				if inst:IsA("MeshPart") and inst.TextureID ~= "" then
					s.TextureID = s.TextureID or inst.TextureID
					inst.TextureID = ""
				end
			elseif inst:IsA("Decal") or inst:IsA("Texture") then
				if not saved[inst] then
					saved[inst] = { Transparency = inst.Transparency }
				end
				inst.Transparency = 1
			elseif inst:IsA("SurfaceAppearance") then
				saved[inst] = { Parent = inst.Parent }
				inst.Parent = nil
			end
		end)
	end

	function M.Enable()
		token += 1
		local mine = token
		maid = Maid.new()
		envSaved = { GlobalShadows = Lighting.GlobalShadows }
		Lighting.GlobalShadows = false
		for prop, value in pairs({ WaterWaveSize = 0, WaterReflectance = 0, Decoration = false }) do
			pcall(function()
				envSaved[prop] = Workspace.Terrain[prop]
				Workspace.Terrain[prop] = value
			end)
		end
		maid:Give(Workspace.DescendantAdded:Connect(strip))
		task.spawn(function()
			local list = Workspace:GetDescendants()
			for i, inst in ipairs(list) do
				if token ~= mine then
					return
				end
				strip(inst)
				if i % 300 == 0 then
					task.wait() -- обработка пачками, чтобы не подвесить игру
				end
			end
		end)
	end

	function M.Disable()
		token += 1
		if maid then
			maid:Clean()
			maid = nil
		end
		pcall(function()
			Lighting.GlobalShadows = envSaved.GlobalShadows
		end)
		for _, prop in ipairs({ "WaterWaveSize", "WaterReflectance", "Decoration" }) do
			if envSaved[prop] ~= nil then
				pcall(function()
					Workspace.Terrain[prop] = envSaved[prop]
				end)
			end
		end
		envSaved = {}
		local list = {}
		for inst, s in pairs(saved) do
			list[#list + 1] = { inst, s }
		end
		saved = setmetatable({}, { __mode = "k" })
		task.spawn(function()
			for i, entry in ipairs(list) do
				pcall(function()
					for prop, value in pairs(entry[2]) do
						entry[1][prop] = value
					end
				end)
				if i % 300 == 0 then
					task.wait()
				end
			end
		end)
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11e Stretch: растянутое разрешение (сжатие картинки по вертикали). Значение вводится вручную.
-- Это матрица масштаба оси Y камеры, как в популярных скриптах "stretched res";
-- применяется после камерного скрипта Roblox, поэтому не накапливается.
-- ----------------------------------------------------------------------------
Modules.Stretch = (function()
	local M = {}
	local BIND = "NNProject_Stretch"
	local bound = false
	local lastY

	function M.Enable()
		if bound then
			return
		end
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 3, function()
			local cam = GetCamera()
			if not cam then
				return
			end
			-- у Scriptable-камеры CFrame никто не сбрасывает: сначала снимаем прошлое растяжение
			if lastY and cam.CameraType == Enum.CameraType.Scriptable then
				cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, 1 / lastY, 0, 0, 0, 1)
			end
			local y = math.clamp(Settings.StretchRes, 0.5, 1)
			cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, y, 0, 0, 0, 1)
			lastY = y
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		lastY = nil
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11g CameraBounce: камера плавно отстаёт от игрока и пружинит (от первого лица не работает)
-- ----------------------------------------------------------------------------
Modules.CameraBounce = (function()
	local M = {}
	local BIND = "NNProject_CamBounce"
	local bound = false
	local off, vel, applied = Vector3.zero, Vector3.zero, Vector3.zero

	function M.Enable()
		if bound then
			return
		end
		bound = true
		off, vel, applied = Vector3.zero, Vector3.zero, Vector3.zero
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 4, function(dt)
			local cam, root = GetCamera(), GetRoot()
			if not cam or not root then
				return
			end
			-- у Scriptable-камеры CFrame не сбрасывается: снимаем прошлое смещение
			if cam.CameraType == Enum.CameraType.Scriptable and applied ~= Vector3.zero then
				cam.CFrame = cam.CFrame - applied
			end
			if IsFirstPerson() then
				off, vel, applied = Vector3.zero, Vector3.zero, Vector3.zero
				return
			end
			dt = math.min(dt, 0.1)
			local strength = Settings.CamBounce / 100
			local pv = root.AssemblyLinearVelocity
			-- цель пружины: камера остаётся позади движения; по вертикали проседает при прыжках и падении
			local target = Vector3.new(-pv.X, -pv.Y * 1.2, -pv.Z) * 0.09 * strength
			local limit = 4 * strength
			if target.Magnitude > limit and limit > 0 then
				target = target.Unit * limit
			end
			vel += ((target - off) * 38 - vel * 8) * dt -- чуть недодемпфированная пружина даёт мягкий отскок
			off += vel * dt
			applied = off
			cam.CFrame = cam.CFrame + off
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11h FPerson: показывает ваше тело от первого лица (камеру не переключает)
-- ----------------------------------------------------------------------------
Modules.FPerson = (function()
	local M = {}
	local BIND = "NNProject_FPerson"
	local bound = false

	local function isHeadPart(part, head)
		if part == head then
			return true
		end
		local acc = part:FindFirstAncestorOfClass("Accessory")
		if acc then
			local handle = acc:FindFirstChild("Handle")
			local att = handle and handle:FindFirstChildOfClass("Attachment")
			if att and head:FindFirstChild(att.Name) then
				return true -- аксессуар на голове остаётся скрытым, чтобы не закрывать обзор
			end
		end
		return false
	end

	function M.Enable()
		if bound then
			return
		end
		bound = true
		-- выполняется после камерного скрипта, который сам прячет тело в первом лице
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 5, function()
			local char = LocalPlayer.Character
			local head = char and char:FindFirstChild("Head")
			if not head or not IsFirstPerson() then
				return -- от третьего лица ничего не меняем
			end
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = isHeadPart(d, head) and 1 or 0
				end
			end
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11i Crosshair: прицел в стиле Minecraft (виден на ShiftLock и от первого лица)
-- ----------------------------------------------------------------------------
Modules.Crosshair = (function()
	local M = {}
	local maid

	function M.Enable()
		maid = Maid.new()
		local root = Create("Frame", {
			Name = "NN_Crosshair", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false, Parent = ScreenGui,
		}, { Create("UIScale", { Name = "Scale" }) })
		maid:Give(root)
		for _, size in ipairs({ { 16, 2 }, { 2, 16 } }) do
			Create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0, 0), Size = UDim2.fromOffset(size[1], size[2]),
				BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.05, BorderSizePixel = 0, Parent = root,
			}, { Create("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.35 }) })
		end
		maid:Give(RunService.RenderStepped:Connect(function()
			root.Visible = IsFirstPerson() or IsLockedCenter()
			root.Scale.Scale = Settings.CrosshairSize / 100
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11j CrosshairBox: плавающий квадрат над поверхностью в центре экрана (ShiftLock или первое лицо).
-- Квадрат парит над точкой попадания луча, ложится по нормали поверхности (повёрнутые блоки и
-- MeshPart - по их коллизии), медленно вращается. Невидимые детали пропускаются.
-- ----------------------------------------------------------------------------
Modules.CrosshairBox = (function()
	local M = {}
	local maid

	local function hitUnderCrosshair()
		local cam = GetCamera()
		if not cam then
			return nil
		end
		local vp = cam.ViewportSize
		local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
		local ignore = { FxFolder }
		if LocalPlayer.Character then
			ignore[2] = LocalPlayer.Character
		end
		for _ = 1, 4 do
			rayParams.FilterDescendantsInstances = ignore
			rayParams.RespectCanCollide = false
			local result = Workspace:Raycast(ray.Origin, ray.Direction * 500, rayParams)
			if not result then
				return nil
			end
			if result.Instance.Transparency >= 0.95 then
				ignore[#ignore + 1] = result.Instance
			else
				return result
			end
		end
		return nil
	end

	function M.Enable()
		maid = Maid.new()
		local part = Create("Part", {
			Name = "NN_CrosshairSquare", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
			CastShadow = false, Transparency = 1, Size = Vector3.new(1.2, 0.05, 1.2), Parent = FxFolder,
		})
		maid:Give(part)
		local fills, strokes, guis = {}, {}, {}
		for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local sg = Create("SurfaceGui", {
				Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(128, 128),
				LightInfluence = 0, Enabled = false, Parent = part,
			})
			pcall(function()
				sg.Brightness = 2.5
			end)
			local stroke = Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4, Transparency = 1 })
			local fill = Create("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundTransparency = 1, Parent = sg }, { stroke })
			guis[#guis + 1], fills[#fills + 1], strokes[#strokes + 1] = sg, fill, stroke
		end

		local current, appear = nil, 0
		maid:Give(RunService.RenderStepped:Connect(function(dt)
			dt = math.min(dt, 0.1)
			local t = os.clock()
			local hit = (IsFirstPerson() or IsLockedCenter()) and hitUnderCrosshair() or nil
			if hit then
				local n = hit.Normal
				local pos = hit.Position + n * (0.35 + math.sin(t * 3) * 0.06) -- парит над поверхностью
				local base = CFrame.lookAt(pos, pos + n) * CFrame.Angles(-math.pi / 2, 0, 0) -- ось Y = нормаль
				local goal = base * CFrame.Angles(0, t * 0.8, 0)
				current = current and current:Lerp(goal, ExpAlpha(16, dt)) or goal
				part.CFrame = current
				appear += (1 - appear) * ExpAlpha(12, dt)
			else
				appear += (0 - appear) * ExpAlpha(12, dt)
			end
			local size = 1.2 * Settings.BoxSize / 100 * (0.6 + 0.4 * appear)
			part.Size = Vector3.new(size, 0.05, size)
			local alpha = Settings.BoxAlpha / 100
			local color = Palette.GetColors()
			for i = 1, #fills do
				guis[i].Enabled = appear > 0.02
				fills[i].BackgroundColor3 = color
				fills[i].BackgroundTransparency = alpha + (1 - alpha) * (1 - appear)
				strokes[i].Transparency = 0.1 + 0.9 * (1 - appear)
			end
		end))
	end

	function M.Disable()
		if maid then
			maid:Clean()
			maid = nil
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.11k ForceThird: камера всегда от 3 лица в любой игре, со своим FOV.
-- Стандартная камера: поднимается минимальный зум. Кастомные системы (первое лицо, Scriptable):
-- если камера оказалась у головы, она отодвигается назад вдоль взгляда (со стеной не пересекается).
-- Совместимо с "Отставанием камеры", косметика при этом показывается как в третьем лице.
-- ----------------------------------------------------------------------------
Modules.ForceThird = (function()
	local M = {}
	local BIND = "NNProject_ForceThird"
	local bound = false
	local saved

	function M.Enable()
		if bound then
			return
		end
		bound = true
		saved = {
			Mode = LocalPlayer.CameraMode,
			Min = LocalPlayer.CameraMinZoomDistance,
			Max = LocalPlayer.CameraMaxZoomDistance,
		}
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
			local cam = GetCamera()
			local char = LocalPlayer.Character
			local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
			if not cam or not head then
				return
			end
			local dist = Settings.ThirdDistance
			pcall(function()
				if LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
					LocalPlayer.CameraMode = Enum.CameraMode.Classic
				end
				if LocalPlayer.CameraMaxZoomDistance < dist then
					LocalPlayer.CameraMaxZoomDistance = dist
				end
				if LocalPlayer.CameraMinZoomDistance < dist then
					LocalPlayer.CameraMinZoomDistance = dist
				end
			end)
			-- камера слишком близко к голове (первое лицо чужой системы): отодвигаем назад
			local headPos = head.Position
			local camCF = cam.CFrame
			if (camCF.Position - headPos).Magnitude < 3.5 then
				local back = -camCF.LookVector
				local result = Raycast(headPos, back * dist, char, true)
				local d = result and math.max(result.Distance - 0.4, 0.5) or dist
				cam.CFrame = CFrame.new(headPos + back * d) * (camCF - camCF.Position)
			end
			cam.FieldOfView += (Settings.ThirdFov - cam.FieldOfView) * ExpAlpha(10, dt)
		end)
	end

	function M.Disable()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(BIND)
		end
		if saved then
			local s = saved
			saved = nil
			pcall(function()
				LocalPlayer.CameraMinZoomDistance = s.Min
				LocalPlayer.CameraMaxZoomDistance = s.Max
				LocalPlayer.CameraMode = s.Mode
			end)
		end
	end

	return M
end)()

-- ----------------------------------------------------------------------------
-- 8.12 Интерфейсные "модули" (ватермарка, звуки, уведомления)
-- ----------------------------------------------------------------------------
local function WmToggle(field)
	return {
		Enable = function()
			Watermark.Show[field] = true
			Watermark.Refresh()
		end,
		Disable = function()
			Watermark.Show[field] = false
			Watermark.Refresh()
		end,
	}
end
Modules.WmFps = WmToggle("Fps")
Modules.WmPing = WmToggle("Ping")
Modules.WmNick = WmToggle("Nick")
Modules.WmTariff = WmToggle("Tariff")

Modules.Sounds = {
	Enable = function()
		Sfx.Enabled = true
	end,
	Disable = function()
		Sfx.Enabled = false
	end,
}

Modules.Notifications = {
	Enable = function()
		Notify.Enabled = true
	end,
	Disable = function()
		Notify.Enabled = false
	end,
}

-- Скрытые функции экипировки (выбираются через меню "[Выбор]", отдельной строки нет)
RegisterFeature("Cape", T("Плащ"), T("Экипировка"))


-- ============================================================================
-- 9. МЕНЕДЖЕР ФУНКЦИЙ
-- ============================================================================
local Menu

local function SetFeature(id, enabled, silent)
	local feature = Features[id]
	local module = Modules[id]
	if not feature or not module or feature.Enabled == enabled then
		return false
	end

	local ok, err
	if enabled and Cosmetics.Hidden and Cosmetics.Ids[id] then
		Cosmetics.Suspended[id] = true -- в первом лице не создаём, включится при выходе из него
		ok = true
	elseif not enabled and Cosmetics.Suspended[id] then
		Cosmetics.Suspended[id] = nil
		ok = true
	else
		ok, err = pcall(enabled and module.Enable or module.Disable)
	end
	if not ok then
		warn("[NN-Project] " .. id .. ": " .. tostring(err))
		if enabled then
			pcall(module.Disable)
		end
		local message = tostring(err)
		if #message > 110 then
			message = string.sub(message, 1, 110) .. "..."
		end
		Notify.Error(
			string.format(T("Не удалось %s «%s».\n%s"), enabled and T("включить") or T("выключить"), feature.Name, message),
			enabled and ERR.ENABLE or ERR.DISABLE,
			T("Сбой модуля")
		)
		if feature.UI then
			feature.UI.Set(feature.Enabled, false)
		end
		return false
	end

	feature.Enabled = enabled
	if feature.UI then
		feature.UI.Set(enabled, false)
	end
	if Menu and Menu.RefreshDeps then
		Menu.RefreshDeps()
	end
	if not silent then
		Sfx.Play(enabled and "On" or "Off", 0.6)
		Notify.Info(
			string.format(T("Модуль «%s» успешно %s."), feature.Name, enabled and T("включён") or T("выключен")),
			feature.Section or CONFIG.ProjectName, nil, true
		)
	end
	return true
end

local function RebuildGear()
	if IsEnabled("Cape") then
		pcall(Modules.Cape.Disable)
		pcall(Modules.Cape.Enable)
	end
end

-- ============================================================================
-- 10. ГЛАВНОЕ МЕНЮ (компактное)
-- ============================================================================
Menu = { IsOpen = false, Locked = true }
local WINDOW_W, WINDOW_H = 620, 360
local ROW_H = 56

local Window = Create("Frame", {
	Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false, Parent = ScreenGui,
})
local Scaler = Create("Frame", {
	Name = "Scaler", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(WINDOW_W, WINDOW_H), BackgroundTransparency = 1, Parent = Window,
}, { Create("UIScale", { Name = "UIScale" }) })
local WindowScale = Scaler.UIScale

local Main = Make("CanvasGroup", {
	Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 16),
	Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, GroupTransparency = 1, Active = true,
	Skin = { BackgroundColor3 = "Background" }, Parent = Scaler,
}, {
	Corner(UDim.new(0, 34)),
	Make("UIStroke", { Thickness = 1, Transparency = 0.3, Skin = { Color = "Stroke" } }),
	Create("UIScale", { Name = "Pop", Scale = 0.94 }),
})
local PopScale = Main.Pop

function Menu.UpdateScale(instant)
	local cam = GetCamera()
	local viewport = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local fit = math.min(viewport.X / (WINDOW_W + 40), viewport.Y / (WINDOW_H + 40))
	local scale = math.clamp(fit, 0.5, 1.25) * UI_SCALES[Settings.UiScale]
	if instant then
		WindowScale.Scale = scale
	else
		Tween(WindowScale, TI.Medium, { Scale = scale })
	end
end

do
	local connection
	local function hook()
		if connection then
			connection:Disconnect()
		end
		local cam = GetCamera()
		if cam then
			connection = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				Menu.UpdateScale(false)
			end)
		end
	end
	hook()
	Root:Give(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		hook()
		Menu.UpdateScale(true)
	end))
	Root:Give(function()
		if connection then
			connection:Disconnect()
		end
	end)
	Menu.UpdateScale(true)
end

-- ---------------------------------------------------------------- шапка
local Header = Create("Frame", {
	Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), Active = true, Parent = Main,
})
Make("TextLabel", {
	Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 10), Size = UDim2.fromOffset(260, 24),
	Font = Enum.Font.RobotoMono, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
	Text = CONFIG.ProjectName, Skin = { TextColor3 = "Accent" }, Parent = Header,
})
Make("TextLabel", {
	Name = "Build", BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 34), Size = UDim2.fromOffset(300, 16),
	Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	Text = CONFIG.BuildLabel, Skin = { TextColor3 = "Muted" }, Parent = Header,
})
-- тонкая линия под шапкой (как в новом макете)
Make("Frame", {
	Name = "HeaderLine", Position = UDim2.fromOffset(20, 62), Size = UDim2.new(1, -40, 0, 3), BorderSizePixel = 0,
	Skin = { BackgroundColor3 = "Panel" }, Parent = Main,
}, { Corner(UDim.new(1, 0)) })

do
	local dragging, dragStart, startPos = false, nil, nil
	Header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = Window.Position
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					conn:Disconnect()
				end
			end)
		end
	end)
	Root:Give(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
end

-- ---------------------------------------------------------------- выпадающий список "[Выбор v]"
local ActivePopup

local function ClosePopup()
	if ActivePopup then
		ActivePopup.Close()
		ActivePopup = nil
	end
end

local function Chevron(parent, anchor, position)
	local box = Create("Frame", { BackgroundTransparency = 1, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(12, 8), Parent = parent })
	for _, rot in ipairs({ 40, -40 }) do
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rot > 0 and 3.5 or 8.5, 3),
			Size = UDim2.fromOffset(7, 2), Rotation = rot, BorderSizePixel = 0,
			BackgroundColor3 = THEME.Text, Parent = box,
		})
	end
	return box
end

local function OpenDropdown(anchorRow, options, current, onSelect)
	ClosePopup()
	local catcher = Create("TextButton", {
		Name = "PopupCatcher", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = Main,
	})
	local factor = WindowScale.Scale * PopScale.Scale
	local rel = (anchorRow.AbsolutePosition - Main.AbsolutePosition) / math.max(factor, 0.01)
	local width, height = 130, #options * 28 + 8
	local x = math.clamp(rel.X + anchorRow.AbsoluteSize.X / factor - width - 8, 6, WINDOW_W - width - 6)
	local y = rel.Y + ROW_H - 8
	if y + height > WINDOW_H - 6 then
		y = math.max(rel.Y - height + 8, 6)
	end

	local popup = Make("CanvasGroup", {
		Name = "Popup", Position = UDim2.fromOffset(x, y - 6), Size = UDim2.fromOffset(width, height),
		GroupTransparency = 1, BorderSizePixel = 0, ZIndex = 41, Skin = { BackgroundColor3 = "Pill" }, Parent = Main,
	}, {
		Corner(UDim.new(0, 10)),
		Make("UIStroke", { Thickness = 1, Transparency = 0.2, Skin = { Color = "Stroke" } }),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		Create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
	})
	Tween(popup, TI.Fast, { GroupTransparency = 0, Position = UDim2.fromOffset(x, y) })

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		catcher:Destroy()
		local tw = Tween(popup, TI.Fast, { GroupTransparency = 1 })
		tw.Completed:Connect(function()
			popup:Destroy()
		end)
	end
	ActivePopup = { Close = close }
	catcher.Activated:Connect(function()
		ClosePopup()
	end)

	for index, name in ipairs(options) do
		local item = Create("TextButton", {
			LayoutOrder = index, Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = THEME.Panel, BackgroundTransparency = 1,
			AutoButtonColor = false, Font = Enum.Font.GothamMedium, TextSize = 13, Text = name, ZIndex = 42,
			TextColor3 = index == current and THEME.AccentSoft or THEME.Text, Parent = popup,
		}, { Corner(UDim.new(0, 8)) })
		item.MouseEnter:Connect(function()
			Tween(item, TI.Fast, { BackgroundTransparency = 0.4 })
		end)
		item.MouseLeave:Connect(function()
			Tween(item, TI.Fast, { BackgroundTransparency = 1 })
		end)
		item.Activated:Connect(function()
			ClosePopup()
			onSelect(index)
		end)
	end
end

-- ---------------------------------------------------------------- пикер цвета (квадрат + кольцо оттенков, HEX и RGB)
local function OpenColorPicker(initial, onChange)
	ClosePopup()
	local pmaid = Maid.new()
	local catcher = Create("TextButton", {
		Name = "PickerCatcher", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, Text = "",
		AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = Main,
	})
	local panel = Make("CanvasGroup", {
		Name = "ColorPicker", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.fromOffset(300, 200), GroupTransparency = 1, BorderSizePixel = 0, ZIndex = 41, Active = true,
		Skin = { BackgroundColor3 = "Pill" }, Parent = Main,
	}, { Corner(UDim.new(0, 16)), Make("UIStroke", { Thickness = 1, Transparency = 0.2, Skin = { Color = "Stroke" } }) })
	Tween(panel, TI.Fast, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0) })

	local CENTER = Vector2.new(82, 82) -- центр кольца внутри области 164x164
	local R_OUT, R_IN, SQ = 80, 60, 38
	local area = Create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 18), Size = UDim2.fromOffset(164, 164), Parent = panel })

	-- кольцо оттенков из 72 повёрнутых сегментов
	local SEGMENTS = 72
	for i = 0, SEGMENTS - 1 do
		local angle = (i + 0.5) / SEGMENTS * math.pi * 2
		local rMid = (R_OUT + R_IN) / 2
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CENTER.X + math.cos(angle) * rMid, CENTER.Y + math.sin(angle) * rMid),
			Size = UDim2.fromOffset(R_OUT - R_IN + 1, 7), Rotation = math.deg(angle), BorderSizePixel = 0,
			BackgroundColor3 = Color3.fromHSV(i / SEGMENTS, 1, 1), Parent = area,
		})
	end

	-- квадрат насыщенности/яркости: цвет оттенка + белый градиент слева + чёрный градиент снизу
	local square = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CENTER.X, CENTER.Y), Size = UDim2.fromOffset(SQ * 2, SQ * 2),
		BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 0, 0), Parent = area,
	}, { Corner(UDim.new(0, 4)) })
	Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = square }, {
		Corner(UDim.new(0, 4)),
		Create("UIGradient", { Transparency = NS({ NSK(0, 0), NSK(1, 1) }) }),
	})
	Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = square }, {
		Corner(UDim.new(0, 4)),
		Create("UIGradient", { Rotation = 90, Transparency = NS({ NSK(0, 1), NSK(1, 0) }) }),
	})
	local sqDot = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 3, Parent = area,
	}, { Corner(UDim.new(1, 0)), Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })
	local ringDot = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 3, Parent = area,
	}, { Corner(UDim.new(1, 0)), Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })

	-- правая колонка: превью, HEX, RGB, кнопка
	local preview = Create("Frame", {
		Position = UDim2.fromOffset(192, 18), Size = UDim2.fromOffset(94, 32), BorderSizePixel = 0, Parent = panel,
	}, { Corner(UDim.new(0, 8)) })
	local function box(x, y, w, placeholder)
		return Make("TextBox", {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 26), BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
			TextSize = 12, TextColor3 = THEME.Text, PlaceholderText = placeholder, ClearTextOnFocus = false, Text = "",
			Skin = { BackgroundColor3 = "Panel" }, Parent = panel,
		}, { Corner(UDim.new(0, 8)) })
	end
	local hexBox = box(192, 58, 94, "#RRGGBB")
	local rBox, gBox, bBox = box(192, 92, 29, "R"), box(224, 92, 29, "G"), box(256, 92, 29, "B")
	local done = Make("TextButton", {
		Position = UDim2.fromOffset(192, 146), Size = UDim2.fromOffset(94, 30), BorderSizePixel = 0, AutoButtonColor = false,
		Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = THEME.Text, Text = T("Готово"), Skin = { BackgroundColor3 = "SwitchOn" }, Parent = panel,
	}, { Corner(UDim.new(1, 0)) })

	local h, s, v = initial:ToHSV()
	local function update(fire)
		local color = Color3.fromHSV(h, s, v)
		square.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		preview.BackgroundColor3 = color
		local a = h * math.pi * 2
		local rMid = (R_OUT + R_IN) / 2
		ringDot.Position = UDim2.fromOffset(CENTER.X + math.cos(a) * rMid, CENTER.Y + math.sin(a) * rMid)
		sqDot.Position = UDim2.fromOffset(CENTER.X - SQ + s * SQ * 2, CENTER.Y - SQ + (1 - v) * SQ * 2)
		hexBox.Text = ColorToHex(color)
		rBox.Text, gBox.Text, bBox.Text = tostring(math.floor(color.R * 255 + 0.5)), tostring(math.floor(color.G * 255 + 0.5)), tostring(math.floor(color.B * 255 + 0.5))
		if fire then
			onChange(color)
		end
	end
	update(false)

	local function setColor(color)
		h, s, v = color:ToHSV()
		update(true)
	end
	hexBox.FocusLost:Connect(function()
		local c = HexToColor(hexBox.Text)
		if c then
			setColor(c)
		else
			update(false)
		end
	end)
	for _, b in ipairs({ rBox, gBox, bBox }) do
		b.FocusLost:Connect(function()
			local r, g, bl = tonumber(rBox.Text), tonumber(gBox.Text), tonumber(bBox.Text)
			if r and g and bl then
				setColor(Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(bl, 0, 255)))
			else
				update(false)
			end
		end)
	end

	-- перетаскивание по кольцу и квадрату (координаты делятся на масштаб интерфейса)
	local hit = Create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), Parent = area })
	local mode
	local function handle(pos)
		local k = area.AbsoluteSize.X / 164
		local d = (pos - area.AbsolutePosition) / math.max(k, 0.01) - CENTER
		if mode == "ring" then
			h = (math.atan2(d.Y, d.X) / (math.pi * 2)) % 1
		elseif mode == "sq" then
			s = math.clamp((d.X + SQ) / (SQ * 2), 0, 1)
			v = 1 - math.clamp((d.Y + SQ) / (SQ * 2), 0, 1)
		end
		update(true)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local k = area.AbsoluteSize.X / 164
		local d = (Vector2.new(input.Position.X, input.Position.Y) - area.AbsolutePosition) / math.max(k, 0.01) - CENTER
		local r = d.Magnitude
		if r >= R_IN - 6 and r <= R_OUT + 8 then
			mode = "ring"
		elseif math.abs(d.X) <= SQ + 4 and math.abs(d.Y) <= SQ + 4 then
			mode = "sq"
		else
			return
		end
		handle(Vector2.new(input.Position.X, input.Position.Y))
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				mode = nil
				conn:Disconnect()
			end
		end)
	end)
	pmaid:Give(UserInputService.InputChanged:Connect(function(input)
		if mode and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			handle(Vector2.new(input.Position.X, input.Position.Y))
		end
	end))

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		pmaid:Clean()
		catcher:Destroy()
		local tw = Tween(panel, TI.Fast, { GroupTransparency = 1 })
		tw.Completed:Connect(function()
			panel:Destroy()
		end)
	end
	ActivePopup = { Close = close }
	catcher.Activated:Connect(function()
		ClosePopup()
	end)
	done.Activated:Connect(function()
		ClosePopup()
	end)
end

-- ---------------------------------------------------------------- построение строк
local depRows = {}       -- строки с зависимостями: { Overlay, Def }
local rowRefreshers = {} -- функции, перечитывающие значения строк (после загрузки конфига)

local function depsMet(def)
	if def.Requires then
		local any = false
		for _, id in ipairs(def.Requires) do
			if IsEnabled(id) then
				any = true
				break
			end
		end
		if not any then
			return false
		end
	end
	if def.When and not def.When() then
		return false
	end
	return true
end

--- Серые (заблокированные) настройки: пока связанная функция выключена, строка не реагирует на нажатия
function Menu.RefreshDeps()
	for _, entry in ipairs(depRows) do
		local met = depsMet(entry.Def)
		entry.Overlay.Active = not met
		Tween(entry.Overlay, TI.Fast, { BackgroundTransparency = met and 1 or 0.4 })
	end
end

function Menu.RefreshRows()
	for _, fn in ipairs(rowRefreshers) do
		pcall(fn)
	end
	Menu.RefreshDeps()
end

local function BuildRow(scroll, def, order, sectionTitle)
	local rightWidth = ({ toggle = 54, button = 70, cycle = 100, dropdown = 104, slider = 124, color = 100, input = 96 })[def.Type]

	local row = Make("TextButton", {
		Name = "Row_" .. (def.Id or def.Name), AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = order, Skin = { BackgroundColor3 = "Panel" }, Parent = scroll,
	}, { Corner(UDim.new(0, 12)) })

	Create("TextLabel", {
		Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -(rightWidth + 20), 0, 20),
		Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = THEME.Text, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Text = def.Name, Parent = row,
	})
	Make("TextLabel", {
		Name = "Desc", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -(rightWidth + 20), 0, 26),
		Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = def.Desc or "", Skin = { TextColor3 = "Muted" }, Parent = row,
	})

	row.MouseEnter:Connect(function()
		Tween(row, TI.Fast, { BackgroundTransparency = 0.55 })
	end)
	row.MouseLeave:Connect(function()
		Tween(row, TI.Fast, { BackgroundTransparency = 1 })
	end)

	if def.Type == "toggle" then
		local track = Make("Frame", {
			Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(40, 22), BorderSizePixel = 0, Skin = { BackgroundColor3 = "SwitchOff" }, Parent = row,
		}, { Corner(UDim.new(1, 0)) })
		local knob = Create("Frame", {
			Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = THEME.Knob, BorderSizePixel = 0, Parent = track,
		}, { Corner(UDim.new(1, 0)) })
		local isOn = false
		local function setSwitch(state, instant)
			isOn = state
			local pos = state and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
			local color = state and THEME.SwitchOn or THEME.SwitchOff
			if instant then
				knob.Position = pos
				track.BackgroundColor3 = color
			else
				Tween(knob, TI.Fast, { Position = pos })
				Tween(track, TI.Fast, { BackgroundColor3 = color })
			end
		end
		Skin.OnChange(function()
			setSwitch(isOn, false)
		end)
		local feature = RegisterFeature(def.Id, def.Name, sectionTitle)
		feature.UI = { Set = setSwitch }
		row.Activated:Connect(function()
			local turningOn = not Features[def.Id].Enabled
			if turningOn and def.Exclusive then
				for _, other in ipairs(def.Exclusive) do
					SetFeature(other, false, true) -- включение одного режима выключает другой
				end
			end
			SetFeature(def.Id, turningOn)
		end)

	elseif def.Type == "button" then
		local pill = Make("TextLabel", {
			Name = "Pill", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(60, 24),
			BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = THEME.Text, Text = T("Запуск"),
			Skin = { BackgroundColor3 = "Indicator" }, Parent = row,
		}, { Corner(UDim.new(1, 0)) })
		row.Activated:Connect(function()
			pill.BackgroundColor3 = THEME.SwitchOn
			Tween(pill, TI.Slow, { BackgroundColor3 = THEME.Indicator })
			local ok, err = pcall(def.OnClick)
			if not ok then
				Notify.Error(T("Не удалось выполнить действие «") .. def.Name .. "».\n" .. tostring(err), ERR.TEST, T("Сбой действия"))
			end
		end)

	elseif def.Type == "cycle" then
		local index = def.Get()
		local pill = Make("TextLabel", {
			Name = "Value", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 24),
			BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = THEME.Text,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = def.Options[index], Skin = { BackgroundColor3 = "Pill" }, Parent = row,
		}, { Corner(UDim.new(1, 0)) })
		rowRefreshers[#rowRefreshers + 1] = function()
			index = def.Get()
			pill.Text = def.Options[index]
		end
		row.Activated:Connect(function()
			local nextIndex = index % #def.Options + 1
			if def.Guard then
				local allowed, reason = def.Guard(nextIndex)
				if not allowed then
					Notify.Error(reason, ERR.TEST, T("Недоступно"))
					return
				end
			end
			index = nextIndex
			pill.Text = def.Options[index]
			pill.BackgroundColor3 = THEME.SwitchOn
			Tween(pill, TI.Slow, { BackgroundColor3 = THEME.Pill })
			local ok, err = pcall(def.OnChange, index)
			if not ok then
				Notify.Error(T("Не удалось применить «") .. def.Name .. "».\n" .. tostring(err), ERR.TEST, T("Сбой настройки"))
			end
			Menu.RefreshDeps()
		end)

	elseif def.Type == "color" then
		local pill = Make("Frame", {
			Name = "Value", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 24),
			BorderSizePixel = 0, Skin = { BackgroundColor3 = "Pill" }, Parent = row,
		}, { Corner(UDim.new(1, 0)) })
		local swatch = Create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(16, 16),
			BorderSizePixel = 0, BackgroundColor3 = def.Get(), Parent = pill,
		}, { Corner(UDim.new(1, 0)) })
		local hex = Create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamMedium,
			TextSize = 11, TextColor3 = THEME.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = ColorToHex(def.Get()), Parent = pill,
		})
		local function paint()
			swatch.BackgroundColor3 = def.Get()
			hex.Text = ColorToHex(def.Get())
		end
		rowRefreshers[#rowRefreshers + 1] = paint
		row.Activated:Connect(function()
			OpenColorPicker(def.Get(), function(color)
				def.OnChange(color)
				paint()
			end)
		end)

	elseif def.Type == "dropdown" then
		local index = def.Get()
		local pill = Make("TextLabel", {
			Name = "Value", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(94, 24),
			BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = THEME.Text,
			TextXAlignment = Enum.TextXAlignment.Left, Text = def.Options[index], Skin = { BackgroundColor3 = "Pill" }, Parent = row,
		}, { Corner(UDim.new(1, 0)), Create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 24) }) })
		Chevron(pill, Vector2.new(1, 0.5), UDim2.new(1, 18, 0.5, 0))
		rowRefreshers[#rowRefreshers + 1] = function()
			index = def.Get()
			pill.Text = def.Options[index]
		end
		row.Activated:Connect(function()
			OpenDropdown(row, def.Options, index, function(newIndex)
				index = newIndex
				pill.Text = def.Options[index]
				pcall(def.OnChange, index)
				Menu.RefreshDeps()
			end)
		end)

	elseif def.Type == "slider" then
		local holder = Create("Frame", {
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(110, 36), Parent = row,
		})
		local valueLabel = Create("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Font = Enum.Font.GothamMedium, TextSize = 12,
			TextColor3 = THEME.Text, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = holder,
		})
		local track = Make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0, 26), Size = UDim2.new(1, 0, 0, 6),
			BorderSizePixel = 0, Skin = { BackgroundColor3 = "SwitchOff" }, Parent = holder,
		}, { Corner(UDim.new(1, 0)) })
		local fill = Make("Frame", {
			Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Skin = { BackgroundColor3 = "SwitchOn" }, Parent = track,
		}, { Corner(UDim.new(1, 0)) })
		local knob = Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = THEME.Knob, BorderSizePixel = 0, Parent = track,
		}, { Corner(UDim.new(1, 0)) })
		local hit = Create("TextButton", {
			BackgroundTransparency = 1, Text = "", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6, 0, 26),
			Size = UDim2.new(1, 12, 0, 28), Parent = holder,
		})

		local function setValue(v, fire)
			local alpha = (v - def.Min) / (def.Max - def.Min)
			fill.Size = UDim2.fromScale(alpha, 1)
			knob.Position = UDim2.fromScale(alpha, 0.5)
			valueLabel.Text = def.Format and def.Format(v) or tostring(v)
			if fire then
				local ok, err = pcall(def.OnChange, v)
				if not ok then
					warn("[NN-Project] slider: " .. tostring(err))
				end
			end
		end
		setValue(def.Get(), false)
		rowRefreshers[#rowRefreshers + 1] = function()
			setValue(def.Get(), false)
		end

		local dragging = false
		local function fromX(x)
			local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			setValue(math.floor(def.Min + a * (def.Max - def.Min) + 0.5), true)
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				fromX(input.Position.X)
				local conn
				conn = input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
						conn:Disconnect()
					end
				end)
			end
		end)
		Root:Give(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				fromX(input.Position.X)
			end
		end))
	end

	if def.Type == "input" then
		local box = Make("TextBox", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(78, 26), BorderSizePixel = 0,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = THEME.Text, ClearTextOnFocus = false, Text = "",
			Skin = { BackgroundColor3 = "Pill" }, Parent = row,
		}, { Corner(UDim.new(1, 0)) })
		local function paint()
			box.Text = def.Format and def.Format(def.Get()) or tostring(def.Get())
		end
		paint()
		rowRefreshers[#rowRefreshers + 1] = paint
		box.FocusLost:Connect(function()
			local v = tonumber((box.Text:gsub(",", ".")))
			if v then
				v = math.floor(math.clamp(v, def.Min, def.Max) * 100 + 0.5) / 100
				local ok, err = pcall(def.OnChange, v)
				if not ok then
					warn("[NN-Project] input: " .. tostring(err))
				end
			end
			paint()
		end)
	end

	-- Затемнение для неактивных настроек: перехватывает ввод, пока зависимость не выполнена
	if def.Requires or def.When then
		local overlay = Make("Frame", {
			Name = "Disabled", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundTransparency = 0.4, ZIndex = 6,
			Active = true, Skin = { BackgroundColor3 = "Background" }, Parent = row,
		}, { Corner(UDim.new(0, 12)) })
		depRows[#depRows + 1] = { Overlay = overlay, Def = def }
	end
end

local function BuildColumn(page, colDef, side, sectionTitle)
	local column = Create("Frame", {
		Name = "Column" .. side, BackgroundTransparency = 1,
		Position = side == 0 and UDim2.new(0, 0, 0, 0) or UDim2.new(0.5, 10, 0, 0),
		Size = UDim2.new(0.5, -10, 1, 0), Parent = page,
	})
	Create("TextLabel", {
		Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamMedium,
		TextSize = 14, TextColor3 = THEME.Text, Text = colDef.Title, Parent = column,
	})
	local scroll = Make("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 24),
		Size = UDim2.new(1, 0, 1, -24), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y,
		Skin = { ScrollBarImageColor3 = "Indicator" }, Parent = column,
	}, {
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }),
		Create("UIPadding", { PaddingBottom = UDim.new(0, 34), PaddingRight = UDim.new(0, 6) }),
	})
	Make("Frame", {
		Name = "Fade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 32),
		BorderSizePixel = 0, ZIndex = 5, Skin = { BackgroundColor3 = "Background" }, Parent = column,
	}, { Create("UIGradient", { Rotation = 90, Transparency = NS({ NSK(0, 1), NSK(1, 0) }) }) })

	for order, rowDef in ipairs(colDef.Rows) do
		BuildRow(scroll, rowDef, order, sectionTitle)
	end
end

-- ---------------------------------------------------------------- тесты
local test = {}
function test.Notification()
	Notify.Info(T("Тестовое уведомление. Визуальные эффекты работают корректно."), T("Проверка"))
end
function test.Error()
	Notify.Error(T("Это тестовая ошибка: так выглядят сообщения о сбоях модулей."), ERR.TEST, T("Проверка"))
end
function test.Shake()
	Modules.ScreenShake.Shake(0.9, 0.7, { Mode = "noise", Frequency = 28, Rotation = 1.3 })
end
function test.Lightning()
	DeathFx.TestLightning()
end
function test.Decay()
	DeathFx.TestDecay()
end

local function names(list)
	local out = {}
	for i, item in ipairs(list) do
		out[i] = type(item) == "table" and item.Name or item
	end
	return out
end

local function Toggle(id, name, desc, requires)
	return { Type = "toggle", Id = id, Name = name, Desc = desc, Requires = requires }
end

local Unload

-- ---------------------------------------------------------------- конфиги: хранилище, сбор и применение
local Config = {}
do
	local DIR = "NN-Project/configs"
	local memory = _G.NNProject_ConfigMemory or {}
	_G.NNProject_ConfigMemory = memory

	local function fsOk()
		return type(writefile) == "function" and type(readfile) == "function" and type(isfolder) == "function"
			and type(makefolder) == "function" and type(listfiles) == "function"
	end
	Config.HasFiles = fsOk()

	local function ensureDir()
		if not isfolder("NN-Project") then
			makefolder("NN-Project")
		end
		if not isfolder(DIR) then
			makefolder(DIR)
		end
	end

	function Config.Sanitize(name)
		name = tostring(name or ""):gsub("[^%w_%-]+", "_"):gsub("^_+", ""):gsub("_+$", "")
		return string.sub(name, 1, 24)
	end

	function Config.List()
		local out = {}
		if Config.HasFiles then
			pcall(function()
				ensureDir()
				for _, path in ipairs(listfiles(DIR)) do
					local name = tostring(path):match("([^/\\]+)%.json$")
					if name then
						out[#out + 1] = name
					end
				end
			end)
		else
			for name in pairs(memory) do
				out[#out + 1] = name
			end
		end
		table.sort(out)
		return out
	end

	function Config.Exists(name)
		for _, n in ipairs(Config.List()) do
			if n == name then
				return true
			end
		end
		return false
	end

	function Config.Write(name, json)
		if Config.HasFiles then
			ensureDir()
			writefile(DIR .. "/" .. name .. ".json", json)
		else
			memory[name] = json
		end
	end

	function Config.Read(name)
		if Config.HasFiles then
			return readfile(DIR .. "/" .. name .. ".json")
		end
		return memory[name]
	end

	function Config.Delete(name)
		if Config.HasFiles then
			if type(delfile) == "function" then
				delfile(DIR .. "/" .. name .. ".json")
			else
				writefile(DIR .. "/" .. name .. ".json", "{}")
			end
		else
			memory[name] = nil
		end
	end

	--- Текущее состояние: настройки, включённые функции, палитра
	function Config.Collect()
		local data = { Version = CONFIG.Version, Settings = {}, Features = {}, Palette = Palette.Index }
		for key, value in pairs(Settings) do
			if typeof(value) == "Color3" then
				data.Settings[key] = ColorToHex(value)
			elseif type(value) == "number" or type(value) == "boolean" then
				data.Settings[key] = value
			end
		end
		for id, feature in pairs(Features) do
			if feature.Enabled and id ~= "Potato" then -- режим картошки в конфиги не попадает
				data.Features[id] = true
			end
		end
		return HttpService:JSONEncode(data)
	end

	local LIMITS = {
		AuraLevel = AURA_LEVELS, UiScale = UI_SCALES, NotifyDurationIndex = NOTIFY_DURATIONS, UiSkin = UI_SKINS,
		GearColor = GEAR_COLORS, CapeMaterial = CAPE_MATERIALS, SnowLevel = SNOW_LEVELS, Time = TIME_PRESETS,
		Fog = FOG_MODES, Grade = GRADES, TargetStyle = TARGET_STYLES, DeathTargets = DEATH_TARGETS,
		WmH = { 1, 2, 3 }, WmV = { 1, 2 }, NotifyH = { 1, 2, 3 }, NotifyV = { 1, 2 },
	}

	function Config.Apply(json)
		local ok, data = pcall(function()
			return HttpService:JSONDecode(json)
		end)
		if not ok or type(data) ~= "table" then
			error(T("файл конфига повреждён"))
		end
		for key, value in pairs(data.Settings or {}) do
			local current = Settings[key]
			if typeof(current) == "Color3" and type(value) == "string" then
				Settings[key] = HexToColor(value) or current
			elseif current ~= nil and type(current) == type(value) then
				Settings[key] = value
			end
		end
		for key, list in pairs(LIMITS) do
			Settings[key] = math.clamp(math.floor(Settings[key]), 1, #list)
		end
		Settings.Fov = math.clamp(Settings.Fov, 40, 120)
		Settings.FogStrength = math.clamp(Settings.FogStrength, 1, 100)
		Settings.WmScale = math.clamp(Settings.WmScale, 60, 160)
		Settings.NotifyScale = math.clamp(Settings.NotifyScale, 60, 150)
		Settings.TargetFov = math.clamp(Settings.TargetFov, 3, 100)
		Settings.TargetRange = math.clamp(Settings.TargetRange, 10, 300)
		Settings.StretchRes = math.clamp(Settings.StretchRes, 0.5, 1)
		Settings.BlurPower = math.clamp(Settings.BlurPower, 0, 100)
		Settings.GlowPower = math.clamp(Settings.GlowPower, 0, 100)
		Settings.FireflySize = math.clamp(Settings.FireflySize, 10, 150)
		Settings.TrailLength = math.clamp(Settings.TrailLength, 1, 80)
		Settings.TrailLife = math.clamp(Settings.TrailLife, 1, 30)
		Settings.TrailWidth = math.clamp(Settings.TrailWidth, 2, 60)
		Settings.OrbitCount = math.clamp(math.floor(Settings.OrbitCount), 2, 16)
		Settings.CamBounce = math.clamp(Settings.CamBounce, 0, 100)
		Settings.BoxSize = math.clamp(Settings.BoxSize, 10, 200)
		Settings.BoxAlpha = math.clamp(Settings.BoxAlpha, 0, 95)
		Settings.CrosshairSize = math.clamp(Settings.CrosshairSize, 50, 200)
		Settings.ThirdDistance = math.clamp(Settings.ThirdDistance, 3, 40)
		Settings.ThirdFov = math.clamp(Settings.ThirdFov, 40, 120)
		Settings.WaveInterval = math.clamp(Settings.WaveInterval, 1, 15)
		Settings.WaveRange = math.clamp(Settings.WaveRange, 3, 25)
		if IsMobile then
			Settings.UiScale = 1 -- на телефоне доступен только масштаб 80%
		end
		Palette.Index = math.clamp(math.floor(tonumber(data.Palette) or Palette.Index), 1, #Palette.Schemes)

		CONFIG.NotifyDuration = NOTIFY_DURATIONS[Settings.NotifyDurationIndex]
		Palette.Changed:Fire()
		Skin.Apply(Settings.UiSkin, false)
		Menu.UpdateScale(false)
		Watermark.Relayout(true)
		Notify.Relayout()
		Env.SetFog(Settings.Fog)
		Env.SetGrade(Settings.Grade)
		TimeCtl.Set(Settings.Time)
		for id in pairs(Features) do
			if id ~= "Potato" then
				SetFeature(id, (data.Features or {})[id] == true, true)
			end
		end
		Menu.RefreshRows()
	end
end

-- ---------------------------------------------------------------- калибровка зоны таргета (FOV)
local function OpenFovCalibration()
	if Menu.Calibrating then
		return
	end
	Menu.Calibrating = true
	local wasWatermark = Watermark.Visible
	local prevNotify = Notify.Enabled
	Notify.Enabled = false
	NotifyHolder.Visible = false -- на время настройки скрываем ватермарку и все уведомления
	if wasWatermark then
		Watermark.SetVisible(false)
	end
	Menu.Close()

	local gui = Create("ScreenGui", {
		Name = "NNProject_TargetFov", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2500,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
	})
	Root:Give(gui)
	local dim = Create("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		Active = true, Parent = gui,
	})
	Tween(dim, TI.Medium, { BackgroundTransparency = 0.25 })

	-- кружок-превью: после сохранения нигде не отображается, это "невидимая" настройка
	local circle = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1, Parent = dim,
	}, { Corner(UDim.new(1, 0)), Create("UIStroke", { Color = THEME.Accent, Thickness = 3 }) })

	-- верхняя кнопка "Готово"
	local topPill = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(240, 52),
		BackgroundColor3 = THEME.Background, BorderSizePixel = 0, Parent = dim,
	}, { Corner(UDim.new(1, 0)) })
	local doneButton = Create("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, 38),
		BackgroundColor3 = THEME.SwitchOn, BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamMedium,
		TextSize = 15, TextColor3 = THEME.Text, Text = T("Готово"), Parent = topPill,
	}, { Corner(UDim.new(1, 0)) })

	-- нижняя часть: подсказка и слайдер процента
	local bottom = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(460, 156),
		BackgroundTransparency = 1, Parent = dim,
	})
	local hint = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 72), BackgroundColor3 = THEME.Background, BorderSizePixel = 0, Parent = bottom,
	}, { Corner(UDim.new(0, 28)) })
	Create("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 1, 0), Font = Enum.Font.GothamMedium,
		TextSize = 14, TextColor3 = THEME.Text, TextWrapped = true,
		Text = T("Выберите нужный вам FOV, в который должны попадать конечности игрока"), Parent = hint,
	})
	local sliderPill = Create("Frame", {
		Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 76), BackgroundColor3 = THEME.Background,
		BorderSizePixel = 0, Parent = bottom,
	}, { Corner(UDim.new(0, 30)) })
	local percentLabel = Create("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(26, 10), Size = UDim2.fromOffset(200, 20), Font = Enum.Font.GothamMedium,
		TextSize = 15, TextColor3 = THEME.AccentSoft, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = sliderPill,
	})
	local track = Create("Frame", {
		Position = UDim2.fromOffset(26, 46), Size = UDim2.new(1, -52, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = sliderPill,
	}, { Corner(UDim.new(1, 0)) })
	local knob = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = THEME.AccentSoft, BorderSizePixel = 0, ZIndex = 2, Parent = track,
	}, { Corner(UDim.new(1, 0)) })
	local hit = Create("TextButton", {
		BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(16, 30), Size = UDim2.new(1, -32, 0, 36), Parent = sliderPill,
	})

	local MIN, MAX = 3, 100
	local function setPercent(p)
		p = math.clamp(math.floor(p + 0.5), MIN, MAX)
		Settings.TargetFov = p
		local cam = GetCamera()
		local diameter = (cam and cam.ViewportSize.Y or 720) * p / 100
		circle.Size = UDim2.fromOffset(diameter, diameter)
		percentLabel.Text = p .. "%"
		knob.Position = UDim2.fromScale((p - MIN) / (MAX - MIN), 0.5)
	end
	setPercent(Settings.TargetFov)

	local dragging = false
	local function fromX(x)
		setPercent(MIN + math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1) * (MAX - MIN))
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(input.Position.X)
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					conn:Disconnect()
				end
			end)
		end
	end)
	local moveConn = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end)

	doneButton.Activated:Connect(function()
		moveConn:Disconnect()
		local out = Tween(dim, TI.Medium, { BackgroundTransparency = 1 })
		for _, child in ipairs(dim:GetChildren()) do
			if child:IsA("GuiObject") and child ~= circle then
				Tween(child, TI.Fast, { BackgroundTransparency = 1 })
			end
		end
		circle:Destroy() -- кружок исчезает: настройка сохранена и больше не отображается
		out.Completed:Wait()
		gui:Destroy()
		Notify.Enabled = prevNotify
		NotifyHolder.Visible = true
		if wasWatermark then
			Watermark.SetVisible(true)
		end
		Menu.Calibrating = false
		Menu.Open()
	end)
end

-- ---------------------------------------------------------------- структура меню
local SECTIONS = {
	{
		Title = T("ВИЗУАЛЫ"),
		Columns = {
			{ Title = T("Персонаж"), Rows = {
				{ Type = "toggle", Id = "TrailTorso", Name = T("Трейл: от торса"), Desc = T("Плоская лента от торса"), Exclusive = { "TrailFeet" } },
				{ Type = "toggle", Id = "TrailFeet", Name = T("Трейл: от ног"), Desc = T("Лента от ног, видна со всех сторон"), Exclusive = { "TrailTorso" } },
				{ Type = "slider", Name = T("Длина"), Desc = T("Макс. длина, студы"), Min = 1, Max = 80, Requires = { "TrailTorso", "TrailFeet" },
					Get = function() return Settings.TrailLength end, Format = function(v) return v .. T(" ст.") end,
					OnChange = function(v)
						Settings.TrailLength = v
						Modules.TrailTorso.Refresh()
						Modules.TrailFeet.Refresh()
					end },
				{ Type = "slider", Name = T("Время"), Desc = T("Секунды жизни"), Min = 1, Max = 30, Requires = { "TrailTorso", "TrailFeet" },
					Get = function() return Settings.TrailLife end, Format = function(v) return string.format(T("%.1f с"), v * 0.1) end,
					OnChange = function(v)
						Settings.TrailLife = v
						Modules.TrailTorso.Refresh()
						Modules.TrailFeet.Refresh()
					end },
				{ Type = "slider", Name = T("Ширина"), Desc = T("Студы"), Min = 2, Max = 60, Requires = { "TrailTorso", "TrailFeet" },
					Get = function() return Settings.TrailWidth end, Format = function(v) return string.format("%.1f", v * 0.1) end,
					OnChange = function(v)
						Settings.TrailWidth = v
						Modules.TrailTorso.Refresh()
						Modules.TrailFeet.Refresh()
					end },
				Toggle("Aura", T("Аура частиц"), T("Частицы и свечение вокруг тела")),
				Toggle("OrbitAura", T("Орбитальная аура"), T("Шары с лентами, покачиваются при ходьбе")),
				{ Type = "slider", Name = T("Орбиты"), Desc = T("Количество шаров"), Min = 2, Max = 16, Requires = { "OrbitAura" },
					Get = function() return Settings.OrbitCount end,
					OnChange = function(v)
						Settings.OrbitCount = v
						if IsEnabled("OrbitAura") and not Cosmetics.Hidden then
							pcall(Modules.OrbitAura.Disable)
							pcall(Modules.OrbitAura.Enable)
						end
					end },
				Toggle("GlowHat", T("Светящаяся шляпа"), T("Конус из лучей над головой")),
			} },
			{ Title = T("Плащ"), Rows = {
				Toggle("Cape", T("Плащ"), T("Один блок, висит на шарнире")),
				{ Type = "cycle", Name = T("Цвет"), Desc = T("Цвет плаща"), Options = names(GEAR_COLORS), Requires = { "Cape" },
					Get = function() return Settings.GearColor end,
					OnChange = function(i) Settings.GearColor = i RebuildGear() end },
				{ Type = "cycle", Name = T("Материал"), Desc = "Neon / Forcefield / Glass", Options = names(CAPE_MATERIALS), Requires = { "Cape" },
					Get = function() return Settings.CapeMaterial end,
					OnChange = function(i) Settings.CapeMaterial = i RebuildGear() end },
			} },
		},
	},
	{
		Title = T("ЭФФЕКТЫ"),
		Columns = {
			{ Title = T("Бой"), Rows = {
				Toggle("ScreenShake", T("Тряска камеры"), T("Реакция на получаемый урон")),
				Toggle("DeathFX", T("Смерть: молния"), T("Разрыв на частицы и молния")),
				Toggle("DeathDecay", T("Смерть: распад"), T("Рассыпается на частицы, без молнии")),
				{ Type = "cycle", Name = T("Цели смерти"), Desc = T("Для кого играет"), Options = DEATH_TARGETS, Requires = { "DeathFX", "DeathDecay" },
					Get = function() return Settings.DeathTargets end, OnChange = function(i) Settings.DeathTargets = i end },
			} },
			{ Title = T("Цель"), Rows = {
				Toggle("TargetAura", T("Таргет-эффект"), T("Аура на цели в прицеле")),
				Toggle("TargetInfo", T("Инфо о цели"), T("HP, ник и Display Name сверху")),
				Toggle("TargetRigs", T("Боты и Rig"), T("Таргет и на ботах с Humanoid"), { "TargetAura", "TargetInfo" }),
				{ Type = "button", Name = T("Зона таргета"), Desc = T("Настроить FOV прицела"), Requires = { "TargetAura", "TargetInfo" },
					OnClick = OpenFovCalibration },
				{ Type = "slider", Name = T("Дистанция"), Desc = T("Макс. дальность"), Min = 10, Max = 300, Requires = { "TargetAura", "TargetInfo" },
					Get = function() return Settings.TargetRange end, Format = function(v) return v .. T(" ст.") end,
					OnChange = function(v) Settings.TargetRange = v end },
				{ Type = "cycle", Name = T("Стиль таргета"), Desc = T("Вид ауры"), Options = TARGET_STYLES, Requires = { "TargetAura" },
					Get = function() return Settings.TargetStyle end,
					OnChange = function(i)
						Settings.TargetStyle = i
						Target.Refresh()
					end },
			} },
		},
	},
	{
		Title = T("МИР"),
		Columns = {
			{ Title = T("Погода и свет"), Rows = {
				Toggle("Snow", T("Снег"), T("Крупный снег по всей карте")),
				{ Type = "cycle", Name = T("Сила снега"), Desc = T("Плотность"), Options = names(SNOW_LEVELS), Requires = { "Snow" },
					Get = function() return Settings.SnowLevel end,
					OnChange = function(i)
						Settings.SnowLevel = i
						if IsEnabled("Snow") then
							pcall(Modules.Snow.Disable)
							pcall(Modules.Snow.Enable)
						end
					end },
				Toggle("Rain", T("Дождь"), T("Тихий быстрый дождь со звуком")),
				Toggle("Fireflies", T("Светлячки"), T("Мягкие огоньки вокруг игрока")),
				{ Type = "color", Name = T("Цвет"), Desc = T("Светлячки"), Requires = { "Fireflies" },
					Get = function() return Settings.FireflyColor end,
					OnChange = function(c)
						Settings.FireflyColor = c
						Modules.Fireflies.Refresh()
					end },
				{ Type = "slider", Name = T("Размер"), Desc = T("Светлячки"), Min = 10, Max = 150, Requires = { "Fireflies" },
					Get = function() return Settings.FireflySize end, Format = function(v) return v .. "%" end,
					OnChange = function(v)
						Settings.FireflySize = v
						Modules.Fireflies.Refresh()
					end },
				{ Type = "cycle", Name = T("Время суток"), Desc = T("Фиксирует время"), Options = names(TIME_PRESETS),
					Get = function() return Settings.Time end, OnChange = function(i) TimeCtl.Set(i) end },
				{ Type = "cycle", Name = T("Туман"), Desc = T("Пресеты и кастом"), Options = names(FOG_MODES),
					Get = function() return Settings.Fog end, OnChange = function(i) Env.SetFog(i) end },
				{ Type = "color", Name = T("Цвет тумана"), Desc = T("Для режима «Кастом.»"),
					When = function() return FOG_MODES[Settings.Fog].Custom == true end,
					Get = function() return Settings.FogColor end,
					OnChange = function(c)
						Settings.FogColor = c
						Env.LiveFog()
					end },
				{ Type = "slider", Name = T("Сила тумана"), Desc = T("Для режима «Кастом.»"), Min = 1, Max = 100,
					When = function() return FOG_MODES[Settings.Fog].Custom == true end,
					Get = function() return Settings.FogStrength end, Format = function(v) return v .. "%" end,
					OnChange = function(v)
						Settings.FogStrength = v
						Env.LiveFog()
					end },
			} },
			{ Title = T("Поверхность"), Rows = {
				Toggle("FootTrails", T("Следы шагов"), T("Светящиеся отпечатки на полу")),
				Toggle("WalkWaves", T("Волны при ходьбе"), T("Круги от шагов, прыжка и падения")),
				{ Type = "slider", Name = T("Интервал волн"), Desc = T("Секунды между"), Min = 1, Max = 15, Requires = { "WalkWaves" },
					Get = function() return Settings.WaveInterval end, Format = function(v) return string.format(T("%.1f с"), v * 0.1) end,
					OnChange = function(v) Settings.WaveInterval = v end },
				{ Type = "slider", Name = T("Дальность волн"), Desc = T("Радиус, студы"), Min = 3, Max = 25, Requires = { "WalkWaves" },
					Get = function() return Settings.WaveRange end, Format = function(v) return v .. T(" ст.") end,
					OnChange = function(v) Settings.WaveRange = v end },
				Toggle("Potato", T("Режим картошки"), T("Убирает текстуры, только у вас")),
			} },
		},
	},
	{
		Title = T("ЭКРАН"),
		Columns = {
			{ Title = T("Ватермарка"), Rows = {
				Toggle("WmFps", "FPS", T("Показывать FPS")),
				Toggle("WmPing", T("Пинг"), T("Показывать пинг")),
				Toggle("WmNick", T("Ник"), T("Показывать ваш ник")),
				Toggle("WmTariff", T("Тариф"), T("Показывать тариф")),
				{ Type = "slider", Name = T("Размер"), Desc = T("Ватермарка"), Min = 60, Max = 160,
					Get = function() return Settings.WmScale end, Format = function(v) return v .. "%" end,
					OnChange = function(v)
						Settings.WmScale = v
						Watermark.Relayout(true)
					end },
				{ Type = "cycle", Name = T("Позиция X"), Desc = T("Ватермарка"), Options = { T("Лево"), T("Центр"), T("Право") },
					Get = function() return Settings.WmH end,
					OnChange = function(i)
						Settings.WmH = i
						Watermark.Relayout(false)
					end },
				{ Type = "cycle", Name = T("Позиция Y"), Desc = T("Ватермарка"), Options = { T("Вверху"), T("Внизу") },
					Get = function() return Settings.WmV end,
					OnChange = function(i)
						Settings.WmV = i
						Watermark.Relayout(false)
					end },
			} },
			{ Title = T("Картинка"), Rows = {
				{ Type = "cycle", Name = T("Цветокоррекция"), Desc = T("Пресеты и кастом"), Options = names(GRADES),
					Get = function() return Settings.Grade end, OnChange = function(i) Env.SetGrade(i) end },
				{ Type = "color", Name = T("Цвет тона"), Desc = T("Для режима «Кастом.»"),
					When = function() return GRADES[Settings.Grade].Custom == true end,
					Get = function() return Settings.GradeTint end,
					OnChange = function(c)
						Settings.GradeTint = c
						Env.LiveGrade()
					end },
				Toggle("Atmosphere", T("Кино-свечение"), T("Bloom и блюр на скорости")),
				{ Type = "slider", Name = T("Блюр"), Desc = T("Сила на скорости"), Min = 0, Max = 100, Requires = { "Atmosphere" },
					Get = function() return Settings.BlurPower end, Format = function(v) return v .. "%" end,
					OnChange = function(v) Settings.BlurPower = v end },
				{ Type = "slider", Name = T("Свечение"), Desc = T("Сила bloom"), Min = 0, Max = 100, Requires = { "Atmosphere" },
					Get = function() return Settings.GlowPower end, Format = function(v) return v .. "%" end,
					OnChange = function(v)
						Settings.GlowPower = v
						Modules.Atmosphere.Refresh()
					end },
			} },
		},
	},
	{
		Title = T("КАМЕРА"),
		Columns = {
			{ Title = T("Камера"), Rows = {
				Toggle("Fov", T("Свой FOV"), T("Включить управление FOV")),
				{ Type = "slider", Name = T("Значение FOV"), Desc = "40 - 120", Min = 40, Max = 120, Requires = { "Fov" },
					Get = function() return Settings.Fov end, Format = function(v) return v .. "°" end,
					OnChange = function(v) Settings.Fov = v end },
				Toggle("Stretch", T("Растяг экрана"), T("Сжимает картинку по вертикали")),
				{ Type = "input", Name = T("Значение"), Desc = T("Растяг: 0.50 - 1.00"), Min = 0.5, Max = 1, Requires = { "Stretch" },
					Get = function() return Settings.StretchRes end, Format = function(v) return string.format("%.2f", v) end,
					OnChange = function(v) Settings.StretchRes = v end },
				Toggle("CameraBounce", T("Отставание камеры"), T("Плавно, не от 1 лица")),
				{ Type = "slider", Name = T("Сила"), Desc = T("Отставание камеры"), Min = 0, Max = 100, Requires = { "CameraBounce" },
					Get = function() return Settings.CamBounce end, Format = function(v) return v .. "%" end,
					OnChange = function(v) Settings.CamBounce = v end },
				Toggle("ForceThird", T("Всегда от 3 лица"), T("Работает в любой игре")),
				{ Type = "slider", Name = T("Дистанция"), Desc = T("Камера от 3 лица"), Min = 3, Max = 40, Requires = { "ForceThird" },
					Get = function() return Settings.ThirdDistance end, Format = function(v) return v .. T(" ст.") end,
					OnChange = function(v) Settings.ThirdDistance = v end },
				{ Type = "slider", Name = "FOV", Desc = T("FOV этой функции"), Min = 40, Max = 120, Requires = { "ForceThird" },
					Get = function() return Settings.ThirdFov end, Format = function(v) return v .. "°" end,
					OnChange = function(v) Settings.ThirdFov = v end },
				Toggle("FPerson", "FPerson", T("Видно своё тело от 1 лица")),
			} },
			{ Title = T("Прицел"), Rows = {
				Toggle("Crosshair", T("Прицел"), T("Крестик в стиле Minecraft")),
				{ Type = "slider", Name = T("Размер"), Desc = T("Прицел"), Min = 50, Max = 200, Requires = { "Crosshair" },
					Get = function() return Settings.CrosshairSize end, Format = function(v) return v .. "%" end,
					OnChange = function(v) Settings.CrosshairSize = v end },
				Toggle("CrosshairBox", T("Квадрат прицела"), T("Квадрат парит над поверхностью")),
				{ Type = "slider", Name = T("Размер"), Desc = T("Квадрат"), Min = 10, Max = 200, Requires = { "CrosshairBox" },
					Get = function() return Settings.BoxSize end, Format = function(v) return v .. "%" end,
					OnChange = function(v) Settings.BoxSize = v end },
				{ Type = "slider", Name = T("Альфа"), Desc = T("Прозрачность квадрата"), Min = 0, Max = 95, Requires = { "CrosshairBox" },
					Get = function() return Settings.BoxAlpha end, Format = function(v) return v .. "%" end,
					OnChange = function(v) Settings.BoxAlpha = v end },
			} },
		},
	},
	{
		Title = T("НАСТРОЙКИ"),
		Columns = {
			{ Title = T("Стиль"), Rows = {
				{ Type = "cycle", Name = T("Стиль меню"), Desc = T("Цвет интерфейса"), Options = names(UI_SKINS),
					Get = function() return Settings.UiSkin end,
					OnChange = function(i)
						Settings.UiSkin = i
						Skin.Apply(i, false)
					end },
				{ Type = "cycle", Name = T("Цвет эффектов"), Desc = T("Неон везде"), Options = names(Palette.Schemes),
					Get = function() return Palette.Index end,
					OnChange = function(i)
						Palette.Index = i
						Palette.Changed:Fire()
					end },
				{ Type = "cycle", Name = T("Сила ауры"), Desc = T("Частицы и свечение"), Options = names(AURA_LEVELS), Requires = { "Aura" },
					Get = function() return Settings.AuraLevel end,
					OnChange = function(i)
						Settings.AuraLevel = i
						if IsEnabled("Aura") then
							pcall(Modules.Aura.Disable)
							pcall(Modules.Aura.Enable)
						end
					end },
				{ Type = "cycle", Name = T("Масштаб меню"), Desc = T("Размер окна"), Options = { "80%", "100%", "120%" },
					Guard = function()
						if IsMobile then
							return false, T("Невозможно сменить масштаб на мобильном устройстве: доступно только 80%.")
						end
						return true
					end,
					Get = function() return Settings.UiScale end,
					OnChange = function(i)
						Settings.UiScale = i
						Menu.UpdateScale(false)
					end },
			} },
			{ Title = T("Система"), Rows = {
				Toggle("Sounds", T("Звуки"), T("Звуки интерфейса")),
				Toggle("Notifications", T("Уведомления"), T("Ошибки видны всегда")),
				{ Type = "cycle", Name = T("Время показа"), Desc = T("Уведомления"), Options = { T("3 сек"), T("5 сек"), T("8 сек") }, Requires = { "Notifications" },
					Get = function() return Settings.NotifyDurationIndex end,
					OnChange = function(i)
						Settings.NotifyDurationIndex = i
						CONFIG.NotifyDuration = NOTIFY_DURATIONS[i]
					end },
				{ Type = "slider", Name = T("Размер увед."), Desc = T("Уведомления"), Min = 60, Max = 150, Requires = { "Notifications" },
					Get = function() return Settings.NotifyScale end, Format = function(v) return v .. "%" end,
					OnChange = function(v)
						Settings.NotifyScale = v
						Notify.Relayout()
					end },
				{ Type = "cycle", Name = T("Увед.: X"), Desc = T("Позиция"), Options = { T("Лево"), T("Центр"), T("Право") }, Requires = { "Notifications" },
					Get = function() return Settings.NotifyH end,
					OnChange = function(i)
						Settings.NotifyH = i
						Notify.Relayout()
						Notify.Info(T("Так выглядят уведомления."), T("Позиция"), 2, true)
					end },
				{ Type = "cycle", Name = T("Увед.: Y"), Desc = T("Позиция"), Options = { T("Вверху"), T("Внизу") }, Requires = { "Notifications" },
					Get = function() return Settings.NotifyV end,
					OnChange = function(i)
						Settings.NotifyV = i
						Notify.Relayout()
						Notify.Info(T("Так выглядят уведомления."), T("Позиция"), 2, true)
					end },
				Toggle("AntiFling", "Anti Fling", T("Защита от выброса за карту")),
				{ Type = "button", Name = T("Тест уведомления"), Desc = T("Информационное окно"), OnClick = test.Notification },
				{ Type = "button", Name = T("Тест ошибки"), Desc = T("Шаблон с кодом"), OnClick = test.Error },
				{ Type = "button", Name = T("Тест тряски"), Desc = T("Тряска камеры"), OnClick = test.Shake },
				{ Type = "button", Name = T("Тест молнии"), Desc = T("Молния рядом с вами"), OnClick = test.Lightning },
				{ Type = "button", Name = T("Тест распада"), Desc = T("Ваше тело рассыпется и вернётся"), OnClick = test.Decay },
				{ Type = "button", Name = T("Отключить всё"), Desc = T("Выключить визуальные модули"),
					OnClick = function()
						for id, feature in pairs(Features) do
							if feature.Enabled and not string.find(id, "^Wm") and id ~= "Sounds" and id ~= "Notifications" then
								SetFeature(id, false, true)
							end
						end
						Notify.Info(T("Все визуальные модули выключены."), T("Система"))
					end },
				{ Type = "button", Name = T("Выгрузить скрипт"), Desc = T("Убрать NN-Project полностью"),
					OnClick = function()
						task.defer(function()
							Unload(true) -- с прощальным сообщением
						end)
					end },
			} },
		},
	},
}

-- ---------------------------------------------------------------- вкладки: боковая панель слева (новый интерфейс)
local tabCount = #SECTIONS

local PagesArea = Create("Frame", {
	Name = "Pages", BackgroundTransparency = 1, Position = UDim2.fromOffset(150, 74), Size = UDim2.new(1, -166, 1, -90), Parent = Main,
})
local Sidebar = Make("Frame", {
	Name = "Sidebar", Position = UDim2.fromOffset(14, 72), Size = UDim2.new(0, 124, 1, -86), BorderSizePixel = 0,
	Skin = { BackgroundColor3 = "Panel" }, Parent = Main,
}, { Corner(UDim.new(0, 28)) })

-- подсветка активного раздела (скользит по боковой панели)
local Indicator = Make("Frame", {
	Name = "Indicator", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5 / tabCount, 0),
	Size = UDim2.new(1, -16, 1 / tabCount, -8), BackgroundTransparency = 0.45, BorderSizePixel = 0,
	Skin = { BackgroundColor3 = "Indicator" }, Parent = Sidebar,
}, { Corner(UDim.new(0, 16)) })

local Pages, TabButtons = {}, {}
local currentTab = 1
local switchToken = 0

for index, section in ipairs(SECTIONS) do
	local page = Create("CanvasGroup", {
		Name = "Page_" .. index, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
		Visible = index == 1, GroupTransparency = index == 1 and 0 or 1, Parent = PagesArea,
	})
	Pages[index] = page
	Make("Frame", {
		Name = "Divider", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.new(0, 3, 1, -50),
		BorderSizePixel = 0, Skin = { BackgroundColor3 = "Stroke" }, Parent = page,
	}, { Corner(UDim.new(1, 0)) })
	for colIndex, colDef in ipairs(section.Columns) do
		BuildColumn(page, colDef, colIndex - 1, section.Title)
	end
	local button = Create("TextButton", {
		Name = "Tab_" .. index, BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 2,
		Position = UDim2.fromScale(0, (index - 1) / tabCount), Size = UDim2.fromScale(1, 1 / tabCount),
		Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = index == 1 and THEME.Text or THEME.Muted,
		Text = section.Title, Parent = Sidebar,
	})
	button.Activated:Connect(function()
		Menu.SelectTab(index)
	end)
	TabButtons[index] = button
end

Skin.OnChange(function()
	for i, button in ipairs(TabButtons) do
		Tween(button, TI.Fast, { TextColor3 = i == currentTab and THEME.Text or THEME.Muted })
	end
end)

function Menu.SelectTab(index, instant)
	if index == currentTab and not instant then
		return
	end
	ClosePopup()
	switchToken += 1
	local token = switchToken
	local old, new = Pages[currentTab], Pages[index]
	local direction = index > currentTab and 1 or -1
	currentTab = index

	for i, button in ipairs(TabButtons) do
		Tween(button, TI.Fast, { TextColor3 = i == index and THEME.Text or THEME.Muted })
	end
	local target = UDim2.new(0.5, 0, (index - 0.5) / tabCount, 0)
	if instant then
		Indicator.Position = target
	else
		Tween(Indicator, TI.Medium, { Position = target })
	end

	for _, page in ipairs(Pages) do
		if page ~= old and page ~= new then
			page.Visible = false
		end
	end
	if instant then
		old.Visible = false
		new.Visible = true
		new.GroupTransparency = 0
		new.Position = UDim2.fromOffset(0, 0)
		return
	end
	Tween(old, TI.Fast, { GroupTransparency = 1, Position = UDim2.fromOffset(0, -18 * direction) })
	task.delay(0.16, function()
		if token ~= switchToken then
			return
		end
		old.Visible = false
		new.Position = UDim2.fromOffset(0, 18 * direction)
		new.GroupTransparency = 1
		new.Visible = true
		Tween(new, TI.Medium, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
	end)
end

-- ---------------------------------------------------------------- панели внутри меню: "О скрипте" и "Конфиги"
local Panels = {}

local function BuildPanel(name)
	local panel = Make("CanvasGroup", {
		Name = name, Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 1, -64), BorderSizePixel = 0,
		GroupTransparency = 1, Visible = false, Active = true, ZIndex = 20, Skin = { BackgroundColor3 = "Background" }, Parent = Main,
	})
	local state = { Panel = panel, Open = false }

	function state.Set(open)
		if open == state.Open then
			return
		end
		state.Open = open
		ClosePopup()
		if open then
			for other, s in pairs(Panels) do
				if s ~= state and s.Open then
					s.Set(false)
				end
			end
			panel.Visible = true
			panel.Position = UDim2.fromOffset(0, 76)
			Tween(panel, TI.Medium, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 64) })
		else
			local tw = Tween(panel, TI.Fast, { GroupTransparency = 1, Position = UDim2.fromOffset(0, 76) })
			tw.Completed:Connect(function()
				if not state.Open then
					panel.Visible = false
				end
			end)
		end
	end

	local back = Make("TextButton", {
		Name = "Back", BackgroundTransparency = 1, AutoButtonColor = false, Position = UDim2.fromOffset(20, 4), Size = UDim2.fromOffset(80, 22),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = T("   Назад"),
		Skin = { TextColor3 = "AccentSoft" }, ZIndex = 21, Parent = panel,
	})
	for _, rot in ipairs({ -40, 40 }) do
		Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5, rot < 0 and 7 or 15), Size = UDim2.fromOffset(8, 2),
			Rotation = rot, BorderSizePixel = 0, BackgroundColor3 = THEME.AccentSoft, ZIndex = 21, Parent = back,
		})
	end
	back.Activated:Connect(function()
		state.Set(false)
	end)
	Panels[name] = state
	return panel, state
end

local function HeaderButton(text, xOffset, width)
	local button = Make("TextButton", {
		Name = "Btn_" .. text, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xOffset, 0, 12), Size = UDim2.fromOffset(width, 22),
		BackgroundTransparency = 1, AutoButtonColor = false, Font = Enum.Font.Gotham, TextSize = 13, Text = text,
		Skin = { TextColor3 = "Muted" }, Parent = Header,
	})
	button.MouseEnter:Connect(function()
		Tween(button, TI.Fast, { TextColor3 = THEME.Text })
	end)
	button.MouseLeave:Connect(function()
		Tween(button, TI.Fast, { TextColor3 = THEME.Muted })
	end)
	return button
end

-- ---- "О скрипте"
do
	local panel, state = BuildPanel("AboutPanel")
	local scroll = Make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(20, 30), Size = UDim2.new(1, -40, 1, -38),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ZIndex = 21,
		Skin = { ScrollBarImageColor3 = "Indicator" }, Parent = panel,
	}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }) })

	local order = 0
	local function line(text, size, font, skinKey, height)
		order += 1
		return Make("TextLabel", {
			LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or size + 6), Font = font,
			TextSize = size, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Text = text, ZIndex = 21,
			TextColor3 = THEME.Text, Skin = skinKey and { TextColor3 = skinKey } or nil, Parent = scroll,
		})
	end
	line(T("Версия ") .. CONFIG.Version .. (CONFIG.Patch ~= "" and (" F" .. CONFIG.Patch) or "") .. " | " .. CONFIG.Generation, 13, Enum.Font.Gotham, "Muted", 18)
	line(T("Разработчики"), 15, Enum.Font.GothamBold, nil, 24)
	for _, name in ipairs({ "Claude Sonnet 5.5", "ChatGPT", T("великий китаец DeepSeek"), "vio.dev", "KonataTrue", T("Gemini (с деменцией)") }) do
		line("•  " .. name, 14, Enum.Font.GothamMedium, nil, 20)
	end
	line(T("ВСЕ ПРАВА ЗАЩИЩЕНЫ ВЛАДЕЛЬЦЕМ vio.dev"), 12, Enum.Font.GothamBold, "Muted", 30)

	local button = HeaderButton(T("О скрипте"), -20, 84)
	button.Activated:Connect(function()
		state.Set(not state.Open)
	end)
	Menu.SetAbout = state.Set
end

-- ---- "Конфиги": список, сохранить / загрузить / переписать / удалить (с подтверждением)
do
	local panel, state = BuildPanel("ConfigPanel")
	local selected = nil

	local list = Make("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(20, 32), Size = UDim2.fromOffset(250, 190),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ZIndex = 21,
		Skin = { ScrollBarImageColor3 = "Indicator" }, Parent = panel,
	}, {
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }),
		Create("UIPadding", { PaddingRight = UDim.new(0, 6) }),
	})
	local emptyLabel = Make("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 40), Size = UDim2.fromOffset(250, 40), Font = Enum.Font.Gotham,
		TextSize = 13, Text = T("Конфигов пока нет. Введите имя справа и нажмите «Сохранить»."), TextWrapped = true, ZIndex = 21,
		Skin = { TextColor3 = "Muted" }, Parent = panel,
	})

	local function refreshList()
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		local names = Config.List()
		emptyLabel.Visible = #names == 0
		if selected and not table.find(names, selected) then
			selected = nil
		end
		for i, name in ipairs(names) do
			local item = Make("TextButton", {
				LayoutOrder = i, Size = UDim2.new(1, 0, 0, 34), BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 22,
				Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = name,
				BackgroundColor3 = name == selected and THEME.Pill or THEME.Panel,
				TextColor3 = name == selected and THEME.AccentSoft or THEME.Text, Parent = list,
			}, { Corner(UDim.new(0, 10)), Create("UIPadding", { PaddingLeft = UDim.new(0, 12) }) })
			item.Activated:Connect(function()
				selected = name
				refreshList()
			end)
		end
	end

	-- окно подтверждения поверх панели
	local function confirm(text, onYes)
		local dim = Create("TextButton", {
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Text = "", AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = panel,
		})
		local card = Make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 130), BorderSizePixel = 0,
			ZIndex = 31, Skin = { BackgroundColor3 = "Pill" }, Parent = dim,
		}, { Corner(UDim.new(0, 16)) })
		Create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 56), Font = Enum.Font.GothamMedium,
			TextSize = 14, TextColor3 = THEME.Text, TextWrapped = true, Text = text, ZIndex = 32, Parent = card,
		})
		local function btn(label, x, accent)
			return Make("TextButton", {
				Position = UDim2.fromOffset(x, 80), Size = UDim2.fromOffset(126, 34), BorderSizePixel = 0, AutoButtonColor = false,
				Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = THEME.Text, Text = label, ZIndex = 32,
				Skin = { BackgroundColor3 = accent and "SwitchOn" or "Indicator" }, Parent = card,
			}, { Corner(UDim.new(1, 0)) })
		end
		local yes, no = btn(T("Да"), 16, true), btn(T("Отмена"), 158, false)
		yes.Activated:Connect(function()
			dim:Destroy()
			onYes()
		end)
		no.Activated:Connect(function()
			dim:Destroy()
		end)
	end

	local function guarded(fn)
		local ok, err = pcall(fn)
		if not ok then
			Notify.Error(tostring(err), "NN-E301", T("Конфиги"))
		end
	end

	-- правая колонка: имя нового конфига и кнопки
	local nameBox = Make("TextBox", {
		Position = UDim2.fromOffset(290, 32), Size = UDim2.fromOffset(190, 32), BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
		TextSize = 13, TextColor3 = THEME.Text, PlaceholderText = T("Имя нового конфига"), ClearTextOnFocus = false, Text = "", ZIndex = 21,
		Skin = { BackgroundColor3 = "Panel" }, Parent = panel,
	}, { Corner(UDim.new(0, 10)) })

	local function actionButton(text, y, accent, callback)
		local b = Make("TextButton", {
			Position = UDim2.fromOffset(290, y), Size = UDim2.fromOffset(190, 34), BorderSizePixel = 0, AutoButtonColor = false,
			Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = THEME.Text, Text = text, ZIndex = 21,
			Skin = { BackgroundColor3 = accent and "SwitchOn" or "Indicator" }, Parent = panel,
		}, { Corner(UDim.new(1, 0)) })
		b.Activated:Connect(function()
			guarded(callback)
		end)
		return b
	end

	local function needSelected()
		if not selected then
			error(T("Сначала выберите конфиг в списке."))
		end
		return selected
	end

	actionButton(T("Сохранить"), 74, true, function()
		local name = Config.Sanitize(nameBox.Text)
		if name == "" then
			name = "config_" .. (#Config.List() + 1)
		end
		if Config.Exists(name) then
			error(T("Конфиг «") .. name .. T("» уже есть. Выберите его и нажмите «Переписать»."))
		end
		Config.Write(name, Config.Collect())
		nameBox.Text = ""
		selected = name
		refreshList()
		Notify.Info(T("Конфиг «") .. name .. T("» сохранён."), T("Конфиги"))
	end)
	actionButton(T("Загрузить"), 114, false, function()
		local name = needSelected()
		Config.Apply(Config.Read(name))
		Notify.Info(T("Конфиг «") .. name .. T("» загружен."), T("Конфиги"))
	end)
	actionButton(T("Переписать"), 154, false, function()
		local name = needSelected()
		confirm(T("Переписать конфиг «") .. name .. T("» текущими настройками?"), function()
			guarded(function()
				Config.Write(name, Config.Collect())
				Notify.Info(T("Конфиг «") .. name .. T("» переписан."), T("Конфиги"))
			end)
		end)
	end)
	actionButton(T("Удалить"), 194, false, function()
		local name = needSelected()
		confirm(T("Удалить конфиг «") .. name .. T("»? Это нельзя отменить."), function()
			guarded(function()
				Config.Delete(name)
				selected = nil
				refreshList()
				Notify.Info(T("Конфиг «") .. name .. T("» удалён."), T("Конфиги"))
			end)
		end)
	end)

	local button = HeaderButton(T("Конфиги"), -112, 66)
	button.Activated:Connect(function()
		if not state.Open then
			refreshList()
			if not Config.HasFiles then
				Notify.Info(T("Файловая система недоступна: конфиги хранятся только до перезахода в игру."), T("Конфиги"), 6)
			end
		end
		state.Set(not state.Open)
	end)
end

-- ---------------------------------------------------------------- открытие / закрытие
function Menu.Open()
	if Menu.IsOpen then
		return
	end
	Menu.IsOpen = true
	Window.Visible = true
	Main.Position = UDim2.new(0.5, 0, 0.5, 16)
	PopScale.Scale = 0.94
	Tween(Main, TI.Medium, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0) })
	Tween(PopScale, TI.Back, { Scale = 1 })
end

function Menu.Close()
	if not Menu.IsOpen then
		return
	end
	Menu.IsOpen = false
	ClosePopup()
	local tw = Tween(Main, TI.In, { GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 16) })
	Tween(PopScale, TI.In, { Scale = 0.94 })
	tw.Completed:Connect(function()
		if not Menu.IsOpen then
			Window.Visible = false
		end
	end)
end

function Menu.Toggle()
	if Menu.Calibrating then
		return
	end
	if Menu.Locked then
		Notify.Info(T("Подождите, скрипт ещё загружается."), T("Загрузка"), 3)
		return
	end
	if Menu.IsOpen then
		Menu.Close()
	else
		Menu.Open()
	end
end

-- Кнопку открытия заменяет ватермарка
Watermark.OnClick = Menu.Toggle


-- ============================================================================
-- 11. ЗАПУСК: ПРЕДУПРЕЖДЕНИЕ -> ОТСЧЁТ -> ИНТРО -> ЗАГРУЗКА -> ГОТОВО
-- ============================================================================
local Boot = {}
local BootGui

local function BootGuiGet()
	if not BootGui or not BootGui.Parent then
		BootGui = Create("ScreenGui", {
			Name = "NNProject_Boot", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
		})
		Root:Give(BootGui)
	end
	return BootGui
end

local function BootScale(vx, vy, w, h)
	local cam = GetCamera()
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / (w + 40), vp.Y / (h + 40)), 0.5, 1.2) * (IsMobile and 0.8 or 1)
end

-- ---------------------------------------------------------------- интро: "Добро пожаловать в..." -> NN -> Project
function Boot.Intro()
	local gui = BootGuiGet()
	local dim = Create("Frame", {
		Name = "IntroDim", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Active = true, Parent = gui,
	})
	local scaleFrame = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1, Parent = dim,
	}, { Create("UIScale", { Scale = BootScale(0, 0, 420, 300) }) })

	local welcome = Create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(500, 40),
		BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 28, TextColor3 = THEME.Text, TextTransparency = 1,
		Text = T("Добро пожаловать в..."), Parent = scaleFrame,
	})

	-- Буква N из трёх полос (две стойки + диагональ); контейнер обрезает концы диагонали ровно по высоте
	local NW, NH, NS_W = 76, 100, 16
	local function buildN(positionX)
		local n = Create("CanvasGroup", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(positionX, 0), Size = UDim2.fromOffset(NW, NH),
			BackgroundTransparency = 1, GroupTransparency = 1, Parent = scaleFrame,
		})
		local function bar(x, y, w, h, rot)
			return Create("Frame", {
				AnchorPoint = rot and Vector2.new(0.5, 0.5) or Vector2.new(0, 0), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
				Rotation = rot or 0, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = n,
			}, {
				Create("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new(Color3.fromRGB(205, 185, 255), Color3.fromRGB(125, 85, 220)),
				}),
			})
		end
		bar(0, 0, NS_W, NH)
		bar(NW - NS_W, 0, NS_W, NH)
		local length = math.sqrt((NW - NS_W) ^ 2 + NH ^ 2) + 8
		bar(NW / 2, NH / 2, NS_W, length, -math.deg(math.atan2(NW - NS_W, NH)))
		return n
	end

	local finalGap = NW - NS_W              -- вторая N встаёт так, что её левая стойка совпадает с правой стойкой первой
	local totalW = finalGap + NW
	local x1 = -totalW / 2
	local n1 = buildN(x1 - 380)
	local n2 = buildN(x1 + finalGap + 380)

	local project = Create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 62), Size = UDim2.fromOffset(400, 34),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 26, TextColor3 = THEME.Text, TextTransparency = 1,
		Text = "P R O J E C T", Parent = scaleFrame,
	})
	local pulse = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1, BorderSizePixel = 0, Parent = scaleFrame,
	}, { Corner(UDim.new(1, 0)) })
	local pulseStroke = Create("UIStroke", { Color = Color3.fromRGB(205, 185, 255), Thickness = 3, Transparency = 1, Parent = pulse })

	local fadeInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	Tween(dim, TI.Slow, { BackgroundTransparency = 0.35 })
	task.wait(0.4)
	Tween(welcome, fadeInfo, { TextTransparency = 0 })
	task.wait(2.0)

	-- Текст поднимается, из-за краёв экрана выезжают две N
	Tween(welcome, TI.Slow, { Position = UDim2.fromOffset(0, -118) })
	Sfx.PlayTimed("Intro", 0.8, 3, 0.7, 0.8)
	local slide = TweenInfo.new(1.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	Tween(n1, slide, { Position = UDim2.fromOffset(x1, 0), GroupTransparency = 0 })
	Tween(n2, slide, { Position = UDim2.fromOffset(x1 + finalGap, 0), GroupTransparency = 0 })
	task.wait(1.15)

	-- Слияние: вспышка-кольцо
	Tween(pulse, TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(340, 340) })
	pulseStroke.Transparency = 0.1
	Tween(pulseStroke, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
	task.wait(0.35)

	-- NN поднимаются на несколько пикселей, на месте нижних пикселей появляется "Project"
	Tween(n1, TI.Slow, { Position = UDim2.fromOffset(x1, -26) })
	Tween(n2, TI.Slow, { Position = UDim2.fromOffset(x1 + finalGap, -26) })
	task.wait(0.3)
	project.Position = UDim2.fromOffset(0, 70)
	Tween(project, TI.Slow, { TextTransparency = 0, Position = UDim2.fromOffset(0, 62) })
	task.wait(0.6)

	task.wait(CONFIG.IntroHold) -- интро стоит неподвижно

	-- ---- загрузка: NN и Project снова поднимаются, появляются полоса и статусы
	Tween(welcome, TI.Slow, { Position = UDim2.fromOffset(0, -156) })
	Tween(n1, TI.Slow, { Position = UDim2.fromOffset(x1, -52) })
	Tween(n2, TI.Slow, { Position = UDim2.fromOffset(x1 + finalGap, -52) })
	Tween(project, TI.Slow, { Position = UDim2.fromOffset(0, 40) })

	local status = Create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 86), Size = UDim2.fromOffset(480, 22),
		BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = THEME.Text,
		TextTransparency = 1, Text = "", Parent = scaleFrame,
	})
	local track = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 114), Size = UDim2.fromOffset(300, 6),
		BackgroundColor3 = Color3.fromRGB(70, 60, 86), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = scaleFrame,
	}, { Corner(UDim.new(1, 0)) })
	local fill = Create("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = THEME.AccentSoft, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = track,
	}, { Corner(UDim.new(1, 0)) })
	task.wait(0.5)
	Tween(status, TI.Medium, { TextTransparency = 0 })
	Tween(track, TI.Medium, { BackgroundTransparency = 0.3 })
	Tween(fill, TI.Medium, { BackgroundTransparency = 0 })

	-- настоящая предзагрузка ассетов идёт параллельно этапу 5.2
	local finished = false
	local ids = {}
	for _, id in pairs(SOUND_IDS) do
		ids[#ids + 1] = tostring(id)
	end

	-- 5.1: проверка среды клиента (4 с, полоса стоит на месте)
	status.Text = T("Проверка среды клиента")
	local function glide(target, seconds) -- плавное заполнение до target
		local tw = Tween(fill, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Size = UDim2.fromScale(target, 1) })
		tw.Completed:Wait()
	end
	glide(0.08, 0.9)
	task.wait(0.8) -- остановка
	glide(0.15, 0.8)
	task.wait(1.5) -- остановка (итого 4 с)

	-- 5.2: загрузка ассетов и звуков (8 с): код меняется каждые 37 мс
	task.spawn(function()
		local assets = { CONFIG.DeathParticleTexture }
		for _, id in ipairs(ids) do
			assets[#assets + 1] = "rbxassetid://" .. id
		end
		pcall(function()
			ContentProvider:PreloadAsync(assets)
		end)
		finished = true
	end)
	local prefix = T("Загрузка ассетов и звуков: ")
	Tween(fill, TweenInfo.new(8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Size = UDim2.fromScale(0.6, 1) }) -- без остановок
	local phaseStart = os.clock()
	while os.clock() - phaseStart < 8 do
		local code = (math.random() < 0.5) and ids[math.random(#ids)]
			or string.format("%06X%06X", math.random(0, 0xFFFFFF), math.random(0, 0xFFFFFF))
		status.Text = prefix .. code
		task.wait(0.037)
	end

	-- 5.3: проверка целостности данных (3.2 с)
	status.Text = T("Проверяю цельность данных")
	glide(0.72, 1.0)
	task.wait(0.8) -- остановка
	glide(0.85, 0.8)
	task.wait(0.6) -- остановка (итого 3.2 с)

	-- 5.4: загрузка скрипта (случайно 8-15 с), полоса идёт неровно, но не откатывается назад
	status.Text = T("Успешно, загружаю скрипт")
	local duration = math.random(8, 15)
	local started = os.clock()
	local shown = 0.85
	while true do
		local dt = RunService.Heartbeat:Wait()
		local elapsed = os.clock() - started
		local k = math.clamp(elapsed / duration, 0, 1)
		local eased = k * k * (3 - 2 * k)
		-- плавное сглаживание каждый кадр: полоса не дёргается и не откатывается назад
		shown += ((0.85 + 0.15 * eased) - shown) * ExpAlpha(5, dt)
		fill.Size = UDim2.fromScale(shown, 1)
		if elapsed >= duration and (finished or elapsed >= duration + 6) then
			break
		end
	end
	Tween(fill, TI.Fast, { Size = UDim2.fromScale(1, 1) })
	task.wait(0.4)

	local fadeOut = TweenInfo.new(1.0, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Tween(welcome, fadeOut, { TextTransparency = 1 })
	Tween(n1, fadeOut, { GroupTransparency = 1 })
	Tween(n2, fadeOut, { GroupTransparency = 1 })
	Tween(project, fadeOut, { TextTransparency = 1 })
	Tween(status, fadeOut, { TextTransparency = 1 })
	Tween(track, fadeOut, { BackgroundTransparency = 1 })
	Tween(fill, fadeOut, { BackgroundTransparency = 1 })
	local out = Tween(dim, fadeOut, { BackgroundTransparency = 1 })
	out.Completed:Wait()
	dim:Destroy()
end

-- ---------------------------------------------------------------- уведомление "Подождите / Загрузка" (случайно 10-20 с)
function Boot.Load()
	local handle = Notify.Loading(
		T("Подождите"),
		T("Загрузка"),
		T("Загружаем скрипт, это займет от 10 до 20 секунд. Проявите терпение пожалуйста.")
	)
	local assets = { CONFIG.DeathParticleTexture }
	for _, id in pairs(SOUND_IDS) do
		assets[#assets + 1] = "rbxassetid://" .. tostring(id)
	end
	local finished = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(assets)
		end)
		finished = true
	end)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end

	-- время загрузки выбирается случайно после окончания интро
	local duration = math.random(CONFIG.MinLoadTime, CONFIG.MaxLoadTime)
	local start = os.clock()
	local shown = 0
	while true do
		local elapsed = os.clock() - start
		-- прогресс идёт рывками, как у настоящей загрузки, но никогда не откатывается назад
		local target = math.clamp(elapsed / duration, 0, 1) * (finished and 1 or 0.95)
		shown = math.max(shown, target - math.random() * 0.04)
		handle.SetProgress(shown)
		if elapsed >= duration and (finished or elapsed >= duration + 6) then
			break
		end
		task.wait(0.15 + math.random() * 0.25)
	end
	handle.SetProgress(1)
	task.wait(0.3)
	handle.Dismiss()
end

-- ---------------------------------------------------------------- финал запуска
function Boot.Ready()
	for _, id in ipairs({ "WmFps", "WmPing", "WmNick", "WmTariff", "Sounds", "Notifications" }) do
		SetFeature(id, true, true)
	end
	Watermark.SetVisible(true)
	Menu.Locked = false
	Menu.RefreshRows()
	-- проверка первого лица каждый кадр, сразу после камеры: косметика не успевает мелькнуть
	RunService:BindToRenderStep("NNProject_Cosmetics", Enum.RenderPriority.Camera.Value + 6, function()
		Cosmetics.Update(IsFirstPerson())
	end)
	Root:Give(function()
		pcall(function()
			RunService:UnbindFromRenderStep("NNProject_Cosmetics")
		end)
	end)
	Notify.Info(T("Скрипт загружен. Меню открывается кликом по ватермарке NN-Hub или клавишей RightShift."), T("Готово"))
	if CONFIG.OpenMenuOnStart then
		Menu.Open()
	end
end

-- ============================================================================
-- 12. ВВОД, ВЫГРУЗКА, API
-- ============================================================================
Root:Give(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	for _, key in ipairs(CONFIG.ToggleKeys) do
		if input.KeyCode == key then
			Menu.Toggle()
			return
		end
	end
end))

local unloading = false

--- graceful = true: показывает прощание "Отключение..." со звуком распада, затем выгружает скрипт
Unload = function(graceful)
	if graceful then
		if unloading then
			return
		end
		unloading = true
		Menu.Locked = true
		Menu.Close()
		Watermark.SetVisible(false)
		Notify.Enabled = false -- новых уведомлений больше нет
		for i = #activeNotifications, 1, -1 do
			activeNotifications[i].Dismiss()
		end
		task.wait(0.4)
		Sfx.PlayTimed("Disintegrate", 0.9, 2.0, 0.05, 0.4)
		local farewell = Notify.Loading(T("Отключение..."), T("Подождите"), T("До следующего запуска!"), true)
		for i = 1, 12 do
			farewell.SetProgress(i / 12)
			task.wait(0.2)
		end
		farewell.Dismiss()
		task.wait(0.5)
	end
	for id, feature in pairs(Features) do
		if feature.Enabled and Modules[id] then
			pcall(Modules[id].Disable)
		end
	end
	pcall(Modules.ScreenShake.Stop)
	pcall(Modules.Atmosphere.Destroy)
	pcall(Modules.Fov.Disable)
	pcall(Target.Destroy)
	pcall(Env.Destroy)
	pcall(TimeCtl.Destroy)
	Root:Clean()
	pcall(function()
		Palette.Changed:Destroy()
	end)
	if ScreenGui then
		ScreenGui:Destroy()
	end
	if FxFolder then
		FxFolder:Destroy()
	end
	if _G.NNProject and _G.NNProject.Unload == Unload then
		_G.NNProject = nil
	end
end

_G.NNProject = {
	Version = CONFIG.Version,
	Notify = Notify,
	Menu = Menu,
	SetFeature = SetFeature,
	Shake = function(intensity, duration, options)
		return Modules.ScreenShake.Shake(intensity, duration, options)
	end,
	HitBurst = function(position, normal, scale)
		return Modules.HitFX.Burst(position, normal, scale)
	end,
	Unload = Unload,
}

-- ============================================================================
-- 13. СТАРТ
-- ============================================================================
Skin.Apply(Settings.UiSkin, true)
Menu.SelectTab(1, true)

task.spawn(function()
	if CONFIG.ShowWarning then
		task.wait(CONFIG.WarningCountdown) -- тихая пауза, без плавающего сообщения
	end
	if CONFIG.ShowIntro then
		Boot.Intro()
	end
	Boot.Ready()
end)
