local widget = plugin:CreateWidget(
    "InteractionKit",
    "Interaction Kit"
)

plugin:Create

widget:AddToggle(
    "Enabled",
    "Enable Interaction Kit",
    true
)

widget:AddSlider(
    "DefaultDistance",
    "Default interaction distance",
    1,
    50,
    10,
    1
)

widget:AddSlider(
    "DefaultDuration",
    "Default interaction duration",
    0,
    10,
    0,
    0.5
)

widget:AddToggle(
    "Debug",
    "Show interaction debug information",
    false
)

widget:AddButton("Install", "Install framework")
widget:AddButton("Update", "Update framework")
widget:AddButton("Uninstall", "Uninstall framework")