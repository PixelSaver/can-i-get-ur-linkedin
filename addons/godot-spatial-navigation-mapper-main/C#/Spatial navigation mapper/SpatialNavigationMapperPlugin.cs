#if TOOLS
using Godot;
using System;

[Tool]
public partial class SpatialNavigationMapperPlugin : EditorPlugin
{
	public override void _EnterTree()
	{
		// Initialization of the plugin goes here.
		AddCustomType("UI-navigation-mapper", "Control", GD.Load<CSharpScript>("res://addons/Spatial navigation mapper/NavMapper.cs"), 
            GD.Load<Texture2D>("res://addons/Spatial navigation mapper/NavMapperIcon.png"));
	}

	public override void _ExitTree()
	{
		// Clean-up of the plugin goes here.
		RemoveCustomType("UI-navigation-mapper");
	}
}
#endif
