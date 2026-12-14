using Godot;
using System;

[Tool]
[GlobalClass]
public partial class NavMapVisualOverride : Resource
{
    // Scaling value for all visualization
    [Export(PropertyHint.Range, "1.0, 10.0, 0.01")] public float visualsScalingValue = 1f;

    // Controls overall opacity of all debug visuals
    [Export(PropertyHint.Range, "0,100.0,0.01,suffix:percent")] public float opacity = 100.0f;

    // Color used for arrows of up-direction mapping
    [Export] public Color upColor = new(0.89f, 0.34f, 0.18f, 1.00f);

    // Color used for arrows of down-direction mapping
    [Export] public Color downColor = new(0.00f, 0.62f, 1.00f, 1.00f);

    // Color used for arrows of left-direction mapping
    [Export] public Color leftColor = new(0.67f, 0.85f, 0.36f, 1.00f);

    // Color used for arrows of right-direction mapping
    [Export] public Color rightColor = new(0.73f, 0.22f, 0.60f, 1.00f);

    // Color used for group container box visuals 
    [Export] public Color groupBoxColor = new(1f, 0.765f, 0.0f, 0.33f);

    // Color used for arrows of up-direction group-to-group mapping
    [Export] public Color groupUpColor = new(1.0f, 0.54f, 0.0f, 1.00f);

    // Color used for arrows of down-direction group-to-group mapping
    [Export] public Color groupDownColor = new(0.00f, 0.30f, 1.00f, 1.00f);

    // Color used for arrows of left-direction group-to-group mapping
    [Export] public Color groupLeftColor = new(0.39f, 0.93f, 0.59f, 1.00f);

    // Color used for arrows of right-direction group-to-group mapping
    [Export] public Color groupRightColor = new(0.98f, 0.13f, 0.4f, 1.00f);

    // Fontsize of group label
    [Export(PropertyHint.Range, "1.0, 100.0, 1.0")] public int groupLabelSize = 12;

    // Controls padding of group container box
    [Export(PropertyHint.Range, "-5.0, 999.0, 1.0")] public int groupBoxPadding = 6;

    // Texture used by group container box
    [Export] public Texture2D containerTex = GD.Load<Texture2D>("res://addons/Spatial navigation mapper/ContainerBorder_box_ants.png");

    // Patch margin of Nine-slice group box texture
    [Export(PropertyHint.Range, "1.0, 999.0, 1.0")] public int groupBoxPatchMargin = 1;

    // Texture used by mapping visualization arrows
    [Export] public Texture2D arrowTex = GD.Load<Texture2D>("res://addons/Spatial navigation mapper/arrow.png");
}
