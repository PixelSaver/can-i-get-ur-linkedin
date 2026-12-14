using Godot;
using System;
using System.Collections.Generic;
using System.Linq;

[Tool]
public partial class NavMapper : Control
{
	[ExportToolButton("Map navigation", Icon = "CanvasItem")]
	public Callable ClickMeButton => Callable.From(QueueRemap);

	bool mappingQueued = false;
	bool debug = false;
	
	// key used alongside alt + (key) to toggle visibility of mapper node.
	[Export] Key altAndToHide = Key.H;
	
	// Controls whether visibility can be toggled via hotkey while at runtime.
	[Export] bool lockVisibilityToggleAtRuntime = true;
	bool visibilityInputLock = false;
	bool emptyWarningPrinted;

	// Disables any automatic in-editor update checks based on node position & scale changes, relying only on manual update calls. At runtime, any position and scale changes are not checked regardless of setting
	[Export] bool disableAutoUpdate = false;
	
	enum AutoUpdateTypes { All, Visualization }
	// Controls whether updates are full re-calculations, or just visualization
	[Export] AutoUpdateTypes updateType = AutoUpdateTypes.All;
	
	// By default element movement and scale change checks happen via physics process update (default: 60 times a second), 'true' limits this by half if for whatever reason the default is too computationally heavy
	[Export] bool limitUpdateFrames = false;

	// Automatically sets base godot focus mode of all mapped nodes to either all or none, to allow for custom navigation control & selection solutions instead
	[Export] bool AllowBaseGodotFocus
	{
		get { return allowBaseGodotFocus; }
		set { allowBaseGodotFocus = value; QueueRemap(); }
	}
	bool allowBaseGodotFocus = true;

	// Controls whether focus targets for next & previous are set to disabled (self), or calculated by godot (empty) - This tool has no custom calculations or debug visuals for either, so 'false' by default
	[Export] bool AllowBaseGodotNextAndPrevious
	{
		get { return allowBaseGodotNextAndPrevious; }
		set { allowBaseGodotNextAndPrevious = value; QueueRemap(); }
	}
	bool allowBaseGodotNextAndPrevious = false;


	[ExportCategory("Parameters")]
	// Control element group array: these store all to-be-mapped target elements, as well as other parameters & data
	[Export] NavMapGroup[] ElementGroups
	{
		get { return elementGroups; }
		set
		{
			elementGroups = value;
			foreach (NavMapGroup group in elementGroups)
				if(group != null) group.parentMapper = this;
			QueueRemap();
		}
	}
	NavMapGroup[] elementGroups = [];

	// Controls how many calculation points are generated for each edge of potential target element (Currently a flat amount for every edge of element regardless of the size of the edge)
	[Export(PropertyHint.Range, "1,999,1.0,suffix: points per edge")]
	int CheckResolution {
		get{ return checkResolution; }
		set{ checkResolution = value; QueueRemap(); }
	}
	int checkResolution = 7;

	// Maximum allowed angle of calculated points to be considered valid
	[Export(PropertyHint.Range, "0,90,0.1,suffix: degrees")] 
	float MaximumTargetAngle {
		get{ return maximumTargetAngle; }
		set{ maximumTargetAngle = value; QueueRemap(); }
	}
	float maximumTargetAngle = 30.0f;

	// Same as maximum target angle, but for group-to-group calculations
	[Export(PropertyHint.Range, "0,90,0.1,suffix: degrees")]
	float MaximumGroupTargetAngle
	{
		get { return maximumGroupTargetAngle; }
		set { maximumGroupTargetAngle = value; QueueRemap(); }
	}
	float maximumGroupTargetAngle = 30.0f;

	// Controls whether for vertical mapping (up / down), origin is calculated from center (false: position.x + width.x / 2) 
    // or from a left-biased position (true: position + width / 4) to give control nodes on the left a higher value
	[Export] bool UseLeftBias
	{
		get { return useLeftBias; }
		set { useLeftBias = value; QueueRemap(); }
	}
	bool useLeftBias = true;

	// Controls maximum distance that a point is allowed to have before it is deemed invalid. -1 sets this as infinite, so no target is ever deemed too far.
	[Export(PropertyHint.Range, "-1.0,4000.0,2.0,suffix:units")]
	float DistanceCutOff
	{
		get { return distanceCutOff; }
		set
		{
			distanceCutOff = value;
			QueueRemap();
		}
	}
	float distanceCutOff = -1.0f;

	// Custom resource used by this node to store and reference calculated mapping data.
	// If to want to manually change calculated in-group pathing, use 'Visualization' auto-update mode.
	// Note that since group-to-group mapping is updated even in visualization-only mode, any nodes outside of node's own group will be removed.
	[Export] Godot.Collections.Dictionary<string, NavMapReference> navigationReferences = [];
	

	[ExportGroup("Visuals")]
	// Resource for overriding debug visual colors and other parameters for easier use of custom visual settings through multiple instances. Note: updating values of override resource does not call a redraw for the parent mapper node it is in
	[Export] public NavMapVisualOverride VisualOverride
	{
		get { return visualOverride; }
		set { visualOverride = value; QueueRedraw(); }
	}
	NavMapVisualOverride visualOverride;
	
	// Scaling value for all visualization
	[Export(PropertyHint.Range, "1.0, 10.0, 0.01")]
	float VisualsScalingValue
	{
		get { return visualsScalingValue; }
		set
		{
			visualsScalingValue = value;
			QueueRedraw();
		}
	}
	float visualsScalingValue = 1f;

	// Controls overall opacity of all debug visuals
	[Export(PropertyHint.Range, "0,100.0,0.01,suffix:percent")] 
	float Opacity{
		get { return opacity; }
		set { opacity = value; QueueRedraw();}
	}
	float opacity = 100.0f;

	
	// Color used for arrows of up-direction mapping
	[Export] Color UpColor
	{
		get { return upColor; }
		set
		{ upColor = value; QueueRedraw(); }
	}
	Color upColor = new(0.89f, 0.34f, 0.18f, 1.00f);
	
	// Color used for arrows of down-direction mapping
	[Export] Color DownColor
	{
		get { return downColor; }
		set { downColor = value; QueueRedraw(); }
	}
	Color downColor = new(0.00f, 0.62f, 1.00f, 1.00f);
	
	// Color used for arrows of left-direction mapping
	[Export] Color LeftColor
	{
		get { return leftColor; }
		set { leftColor = value; QueueRedraw(); }
	}
	Color leftColor = new(0.67f, 0.85f, 0.36f, 1.00f);
	
	// Color used for arrows of right-direction mapping
	[Export] Color RightColor
	{
		get { return rightColor; }
		set { rightColor = value; QueueRedraw(); }
	}
	Color rightColor = new(0.73f, 0.22f, 0.60f, 1.00f);

	//Color used for group container box visuals
	[Export] Color GroupBoxColor
	{
		get { return groupBoxColor; }
		set { groupBoxColor = value; QueueRedraw(); }
	}
	Color groupBoxColor = new(0.95f, 1.0f, 0.0f, 0.298f);

	// Color used for arrows of up-direction group-to-group mapping
	[Export] Color GroupUpColor
	{
		get { return groupUpColor; }
		set { groupUpColor = value; QueueRedraw(); }
	}
	Color groupUpColor = new(1.0f, 0.54f, 0.0f, 1.00f);
	
	//Color used for arrows of down-direction group-to-group mapping
	[Export] Color GroupDownColor
	{
		get { return groupDownColor; }
		set { groupDownColor = value; QueueRedraw(); }
	}
	Color groupDownColor = new(0.00f, 0.30f, 1.00f, 1.00f);
	
	// Color used for arrows of left-direction group-to-group mapping
	[Export] Color GroupLeftColor
	{
		get { return groupLeftColor; }
		set { groupLeftColor = value; QueueRedraw(); }
	}
	Color groupLeftColor = new(0.39f, 0.93f, 0.59f, 1.00f);
	
	// Color used for arrows of right-direction group-to-group mapping
	[Export] Color GroupRightColor
	{
		get { return groupRightColor; }
		set { groupRightColor = value; QueueRedraw(); }
	}
	Color groupRightColor = new(0.98f, 0.13f, 0.4f, 1.00f);

	// Fontsize of group label
	[Export(PropertyHint.Range, "1.0, 100.0, 1.0")] int GroupLabelSize
	{
		get { return groupLabelSize; }
		set { groupLabelSize = value; QueueRedraw(); }
	}
	int groupLabelSize = 12;

	// Controls padding of group container box
	[Export] int GroupBoxPadding
	{
		get { return groupBoxPadding; }
		set { groupBoxPadding = Math.Clamp(value, -1, 999); QueueRedraw(); }
	}
	int groupBoxPadding = 3;

	// Texture used by group container box
	[Export] Texture2D GroupContainerTex
	{
		get { return groupContainerTex; }
		set { groupContainerTex = value; QueueRedraw(); }
	}
	Texture2D groupContainerTex = GD.Load<Texture2D>("uid://cht072dc2s2p2");

	// Patch margin of Nine-slice group box texture
	[Export(PropertyHint.Range, "1.0, 999.0, 1.0")] int GroupBoxPatchMargin
	{
		get { return groupBoxPatchMargin; }
		set { groupBoxPatchMargin = value; QueueRedraw(); }
	}
	int groupBoxPatchMargin = 1;

	// Texture used by mapping visualization arrows
	[Export] Texture2D ArrowTex
	{
		get { return arrowTex; }
		set { arrowTex = value; QueueRedraw(); }
	}
	Texture2D arrowTex = GD.Load<Texture2D>("uid://dgj3g434o5rmx");

	Vector2[] directions = [Vector2.Left, Vector2.Up, Vector2.Right, Vector2.Down];
	List<float> angles = [];
	List<float> finals = [];
	List<float> distances = [];
	List<Vector2> elementSizes = [];
	List<Vector2> elementPositions = [];
	List<Control> pointParents = [];
	List<NavMapGroup> groupPointParents = [];
	List<Vector2> pointPositions = [];
	List<Control> fullListOfElements = [];
	int currentWholeIndex;
	Control currentSelected;

	Texture2D firstItemHighlightTex = GD.Load<Texture2D>("uid://exvsy1yyebiy");
	Texture2D firstItemHighlightTexLeft = GD.Load<Texture2D>("uid://dfctq6rhybo7c");
	Texture2D firstItemHighlightTexRight = GD.Load<Texture2D>("uid://cfx1q0wsu56b7");
	Texture2D firstItemHighlightTexTop = GD.Load<Texture2D>("uid://bb3ockpe82bi7");
	Texture2D firstItemHighlightTexBottom = GD.Load<Texture2D>("uid://8ar028ud6mwl");
	Texture2D firstItemHighlightTexTopLeft = GD.Load<Texture2D>("uid://b33e2g50cfc2q");
	Texture2D firstItemHighlightTexTopRight = GD.Load<Texture2D>("uid://c53ql6tyrc8d7");
	Texture2D firstItemHighlightTexBotLeft = GD.Load<Texture2D>("uid://bcwx6p4hrv1wd");
	Texture2D firstItemHighlightTexBotRight = GD.Load<Texture2D>("uid://bjg4xtviym7sj");

	[Export]
	bool DrawDirectionLetter
	{
		get { return drawDirectionLetter; }
		set { drawDirectionLetter = value; QueueRedraw(); }
	}
	bool drawDirectionLetter = false;

	[Export]
	bool DrawGroupEntryElements
	{
		get { return drawGroupEntryElements; }
		set { drawGroupEntryElements = value; QueueRedraw(); }
	}
	bool drawGroupEntryElements = true;

	int checkFrame;


	public override void _EnterTree()
	{
		foreach (string key in GetNavRefDictionary())
			navigationReferences[key].parentMapper = this;

		foreach (NavMapGroup group in elementGroups)
			group.parentMapper = this;
	}

	public override void _ExitTree()
	{
		foreach (string key in GetNavRefDictionary())
			navigationReferences[key].parentMapper = null;

		foreach (NavMapGroup group in elementGroups)
			group.parentMapper = null;
	}

	public override void _Ready()
	{
		if (Engine.IsEditorHint())
		{
			CheckStartMapping();
		}
		else
		{
			Visible = false;
		}
	}

	public void QueueOnlyManualUpdate(string msg)
	{
		if (updateType == AutoUpdateTypes.Visualization)
		{
			QueueRemap();
		}
	}

	public override void _Notification(int what)
	{
		if (!IsTransformNotificationEnabled()) SetNotifyTransform(true);

		if (what == NotificationDraw)
			DrawVisualization();
	}

	void DrawVisualization()
	{
		// generate group boxes
		DrawGroupBoxes();

		// generate group arrows
		SetupDrawGroupToGroupArrows(visualOverride == null ? arrowTex : visualOverride.arrowTex);

		// generate element arrows
		DrawInGroupArrows(visualOverride == null ? arrowTex : visualOverride.arrowTex);

		// highlight group primary element using a box
		if(drawGroupEntryElements && elementGroups.Length > 1) GenerateGroupFirstSelectionBoxes();

		RenderingServer.CanvasItemSetCustomRect(GetCanvasItem(), true, GetViewportRect());
		RenderingServer.CanvasItemSetDefaultTextureFilter(GetCanvasItem(), RenderingServer.CanvasItemTextureFilter.Nearest);
	}

	void GenerateGroupBoundingBoxes()
	{
		foreach (NavMapGroup group in elementGroups)
		{
			Vector2 smallest = new(999999f, 999999f);
			Vector2 largest = -smallest;
			Control[] elementArray = CreateControlElementArray(group);
			foreach (Control mappableElement in elementArray)
			{
				if (mappableElement.GlobalPosition.X <= smallest.X) smallest.X = mappableElement.GlobalPosition.X;
				if (mappableElement.GlobalPosition.Y <= smallest.Y) smallest.Y = mappableElement.GlobalPosition.Y;

				if (mappableElement.GlobalPosition.X + mappableElement.Size.X >= largest.X) largest.X = mappableElement.GlobalPosition.X + mappableElement.Size.X;
				if (mappableElement.GlobalPosition.Y + mappableElement.Size.Y >= largest.Y) largest.Y = mappableElement.GlobalPosition.Y + mappableElement.Size.Y;
			}

			group.groupBoundingBoxPosition = smallest;

			group.groupBoundingBoxSize = new Vector2(Mathf.Abs(largest.X - smallest.X), Mathf.Abs(largest.Y - smallest.Y));
		}
	}

	void DrawGroupBoxes()
	{
		if (GroupContainerTex == null) { GD.PrintErr("Group container box texture missing"); return; }
		int index = 0;
		foreach (NavMapGroup group in elementGroups)
		{
			if(group != null)
			{
				Rid rectRID = GetCanvasItem();
				Color clr = visualOverride == null ? groupBoxColor : visualOverride.groupBoxColor;
				Color finalColor = ModifyColorAlpha(clr, VisualOpacityValue());
				DrawNinePatchRect(group.groupBoundingBoxPosition, group.groupBoundingBoxSize, groupContainerTex, finalColor, groupBoxPadding, groupBoxPatchMargin, RenderingServer.NinePatchAxisMode.Tile);

				RenderingServer.CanvasItemAddSetTransform(rectRID, new Transform2D(Vector2.Right, Vector2.Down, group.groupBoundingBoxPosition + Vector2.Up * (groupBoxPadding + 4) + Vector2.Left * groupBoxPadding));
				TextServer ts = TextServerManager.GetPrimaryInterface();
				Font baseFont = GetWindow().GetThemeDefaultFont();
				var st = ts.CreateShapedText();
				float size = (visualOverride == null ? groupLabelSize : visualOverride.groupLabelSize) * UsedScalingValue();
				ts.ShapedTextAddString(st, $"Group {index}", baseFont.GetRids(), Mathf.RoundToInt(size));
				ts.ShapedTextDraw(st, rectRID, Vector2.Zero, -1, -1, finalColor);
			}

			index++;
		}
	}

	void DrawNinePatchRect(Vector2 pos, Vector2 boxSize, Texture2D boxTexture, Color color, float padding, int patchMargin, RenderingServer.NinePatchAxisMode axisMode)
	{
		Rid rectRID = GetCanvasItem();
		Vector2 paddingVector = new(padding, padding);
		Transform2D transform = new(Vector2.Right * UsedScalingValue(), Vector2.Down * UsedScalingValue(), pos - paddingVector);
		Vector2 size = boxSize + paddingVector * 2;
		Rect2 rect = new(Vector2.Zero, size / UsedScalingValue());

		RenderingServer.CanvasItemAddSetTransform(rectRID, transform);
		RenderingServer.CanvasItemAddNinePatch(
					rectRID,
					rect,
					new(),
					boxTexture.GetRid(),
					new Vector2(patchMargin, patchMargin), //left top
					new Vector2(patchMargin, patchMargin), //right bottom
					axisMode,
					axisMode,
					true,
					color
		);
	}

	void SetupDrawGroupToGroupArrows(Texture2D arrowTex)
	{
		int arrowWidth = Mathf.RoundToInt(arrowTex.GetSize().Y);
		foreach (NavMapGroup group in elementGroups)
		{
			if(group == null) continue;
			Rid arrowRID = arrowTex.GetRid();

			if (group.directionalGroupTargetIndexUp > -1) {
				DrawGroupArrow(Vector2.Up, elementGroups[group.directionalGroupTargetIndexUp], group, visualOverride == null ? groupUpColor : visualOverride.groupUpColor, arrowRID, arrowWidth);
			}
				
			if (group.directionalGroupTargetIndexLeft > -1) {
				DrawGroupArrow(Vector2.Left, elementGroups[group.directionalGroupTargetIndexLeft], group, visualOverride == null ? groupLeftColor : visualOverride.groupLeftColor, arrowRID, arrowWidth);
			}

			if (group.directionalGroupTargetIndexRight > -1) {
				DrawGroupArrow(Vector2.Right, elementGroups[group.directionalGroupTargetIndexRight], group, visualOverride == null ? groupRightColor : visualOverride.groupRightColor, arrowRID, arrowWidth);
			}

			if (group.directionalGroupTargetIndexBottom > -1) {
				DrawGroupArrow(Vector2.Down, elementGroups[group.directionalGroupTargetIndexBottom], group, visualOverride == null ? groupDownColor : visualOverride.groupDownColor, arrowRID, arrowWidth);
			}
		}
	}

	void DrawGroupArrow(Vector2 direction, NavMapGroup targetGroup, NavMapGroup group, Color color, Rid arrowRID, int arrowWidth)
	{
		bool edgeBeyond = OppositeEdgeBeyondEdge(direction, group.groupBoundingBoxPosition, group.groupBoundingBoxSize, targetGroup.groupBoundingBoxPosition, targetGroup.groupBoundingBoxSize);
		DrawLineFromPositionToTarget(targetGroup.groupBoundingBoxPosition, targetGroup.groupBoundingBoxSize, group.groupBoundingBoxPosition, group.groupBoundingBoxSize, arrowRID, arrowWidth, color, direction, groupBoxPadding, edgeBeyond, false);
	}

	void DrawInGroupArrows(Texture2D arrowTex)
	{
		int arrowWidth = Mathf.RoundToInt(arrowTex.GetSize().Y);
		foreach (string key in GetNavRefDictionary())
		{
			NavMapReference navigationReference = navigationReferences[key];
			if (navigationReference == null) { GD.PrintErr(key + " navigation reference is null?"); return; }

			Control originNode = GetNodeOrNull<Control>(navigationReference.origin);
			if (originNode == null) { GD.PrintErr(key + " origin node is null at in-group arrow draw call, this may be caused by navigation reference building errors - aborting."); return; }

			Control upTarget = TargetIsInSameGroup(navigationReference, navigationReference.Up);
			if(upTarget != null)
				DrawLineFromPositionToTarget(upTarget.GlobalPosition, upTarget.Size, originNode.GlobalPosition, originNode.Size, arrowTex.GetRid(), arrowWidth, 
					visualOverride == null ? upColor : visualOverride.upColor, Vector2.Up, 0f, OppositeEdgeBeyondEdge(Vector2.Up, originNode.GlobalPosition, originNode.Size, upTarget.GlobalPosition, upTarget.Size), useLeftBias);

			Control leftTarget = TargetIsInSameGroup(navigationReference, navigationReference.Left);
			if (leftTarget != null) 
				DrawLineFromPositionToTarget(leftTarget.GlobalPosition, leftTarget.Size, originNode.GlobalPosition, originNode.Size, arrowTex.GetRid(), arrowWidth, 
					visualOverride == null ? leftColor : visualOverride.leftColor, Vector2.Left, 0f, OppositeEdgeBeyondEdge(Vector2.Left, originNode.GlobalPosition, originNode.Size, leftTarget.GlobalPosition, leftTarget.Size), useLeftBias);

			Control rightTarget = TargetIsInSameGroup(navigationReference, navigationReference.Right);
			if (rightTarget != null) 
				DrawLineFromPositionToTarget(rightTarget.GlobalPosition, rightTarget.Size, originNode.GlobalPosition, originNode.Size, arrowTex.GetRid(), arrowWidth, 
					visualOverride == null ? rightColor : visualOverride.rightColor, Vector2.Right, 0f, OppositeEdgeBeyondEdge(Vector2.Right, originNode.GlobalPosition, originNode.Size, rightTarget.GlobalPosition, rightTarget.Size), useLeftBias);

			Control downTarget = TargetIsInSameGroup(navigationReference, navigationReference.Down);
			if(downTarget != null)
				DrawLineFromPositionToTarget(downTarget.GlobalPosition, downTarget.Size, originNode.GlobalPosition, originNode.Size, arrowTex.GetRid(), arrowWidth, 
					visualOverride == null ? downColor : visualOverride.downColor, Vector2.Down, 0f, OppositeEdgeBeyondEdge(Vector2.Down, originNode.GlobalPosition, originNode.Size, downTarget.GlobalPosition, downTarget.Size), useLeftBias);
		}
	}

	Control TargetIsInSameGroup(NavMapReference navigationReference, NodePath matchableTarget)
	{
		if (elementGroups[navigationReference.groupIndex].ElementsToMap.Contains((string)matchableTarget))
			return GetNodeOrNull<Control>(matchableTarget);
		else
			return null;
	}

	void DrawLineFromPositionToTarget(Vector2 targetPosition, Vector2 targetSize, Vector2 originPosition, Vector2 originSize, Rid arrowTexRid, int arrowWidth, Color usedColor, Vector2 direction, float padding, bool targetEdgeBehind, bool useBias)
	{
		Rid rectRID = GetCanvasItem();
		float verticalCheckHorizontalPos = Mathf.Round(originSize.X / (useBias ? 4 : 2));
		Vector2 originStartingPoint = direction switch
		{
			Vector2(0.0f, -1.0f) => originPosition + new Vector2(verticalCheckHorizontalPos, 0 - padding),
			Vector2(0.0f, 1.0f) => 	originPosition + new Vector2(verticalCheckHorizontalPos, originSize.Y + padding),
			Vector2(-1.0f, 0.0f) => originPosition + new Vector2(0 - padding, originSize.Y / 2),
			Vector2(1.0f, 0.0f) => 	originPosition + new Vector2(originSize.X + padding, originSize.Y / 2),
			_ => Vector2.Zero,
		};

		float xPosLimiter = Mathf.Clamp(originStartingPoint.X, targetPosition.X - padding + arrowWidth, targetPosition.X + targetSize.X + padding - arrowWidth);
		float yPosLimiter = Mathf.Clamp(originStartingPoint.Y, targetPosition.Y - padding + arrowWidth, targetPosition.Y + targetSize.Y + padding - arrowWidth);
        Vector2 targetPositionWithOffset = direction switch
        {
            Vector2(0.0f, -1.0f) => new (xPosLimiter, targetPosition.Y + targetSize.Y + padding),
            Vector2(0.0f, 1.0f) =>  new (xPosLimiter, targetPosition.Y - padding),
            Vector2(-1.0f, 0.0f) => new (targetPosition.X + targetSize.X + padding, yPosLimiter),
            Vector2(1.0f, 0.0f) =>  new (targetPosition.X - padding, yPosLimiter),
            _ => Vector2.Zero,
        };

		if (targetEdgeBehind) // this is simply to limit rotation and target position of arrow, in rare instances where specified target edge is away from origin edge
		{
			if(direction.Y != 0f) // is vertical
			{
				if ((targetPosition.X + targetSize.X / 2) > (originPosition.X + originSize.X / 2)) // if target is right
					targetPositionWithOffset = new (targetPosition.X - padding, yPosLimiter);
				else // if target is left
					targetPositionWithOffset = new (targetPosition.X + targetSize.X + padding, yPosLimiter);
			}
			else // is horizontal
			{
				if ((targetPosition.Y + targetSize.Y / 2) > (originPosition.Y + originSize.Y / 2)) // if target is under
					targetPositionWithOffset = new (xPosLimiter, targetPosition.Y - padding);
				else // if target is above
					targetPositionWithOffset = new (xPosLimiter, targetPosition.Y + targetSize.Y + padding);
			}
		}

		Vector2 fromToVector = CalculateRelativeVector(targetPositionWithOffset, originStartingPoint);
		Rect2 rect = new(Vector2.Zero, new Vector2(Mathf.Round(fromToVector.Length() / UsedScalingValue()), arrowWidth));

		Vector2 rightRotated = RotateVectorWithAnother(fromToVector.Normalized().Rotated(-Mathf.Pi / 2.0f), Vector2.Right);
		Vector2 downRotated = RotateVectorWithAnother(fromToVector.Normalized().Rotated(-Mathf.Pi / 2.0f), Vector2.Down);
		Vector2 scalingPositionOffsetter = downRotated * arrowWidth * 0.5f *(UsedScalingValue() - 1.0f);
		Transform2D arrowTransform = new (rightRotated * UsedScalingValue(), downRotated * UsedScalingValue(), originStartingPoint - scalingPositionOffsetter);

		RenderingServer.CanvasItemAddSetTransform(rectRID, arrowTransform);
		RenderingServer.CanvasItemAddTextureRect(rectRID, rect, arrowTexRid, true, ModifyColorAlpha(usedColor, VisualOpacityValue()));
		
		if (drawDirectionLetter)
		{
			Vector2 pos = originStartingPoint + fromToVector * 0.5f + downRotated * arrowWidth * 2.5f * UsedScalingValue();
			DoDrawDirectionLetter(pos, downRotated, rectRID, direction, usedColor);
		}
	}

	void DoDrawDirectionLetter(Vector2 pos, Vector2 downRotated, Rid rectRID, Vector2 direction, Color usedColor)
	{
		int fontSize = Mathf.RoundToInt(12 * UsedScalingValue());
		Vector2 directionalOffsetter = (direction == Vector2.Up || direction == Vector2.Left) ? (downRotated * fontSize / 2) : Vector2.Zero;
		RenderingServer.CanvasItemAddSetTransform(rectRID, new Transform2D(Vector2.Right, Vector2.Down, pos - directionalOffsetter));
		TextServer ts = TextServerManager.GetPrimaryInterface();
		Font baseFont = GetWindow().GetThemeDefaultFont();
		Rid shapedText = ts.CreateShapedText();
		ts.ShapedTextAddString(shapedText, GetDirectionLetter(direction), baseFont.GetRids(), fontSize);
		ts.ShapedTextDraw(shapedText, rectRID, Vector2.Zero, -1, -1, usedColor);
	}

	Godot.Collections.Array<string> GetNavRefDictionary()
	{
		Godot.Collections.Array<string> keys = []; 
		foreach (var (key, _) in navigationReferences)
			keys.Add(key);
		return keys;
	}

	void GenerateGroupFirstSelectionBoxes()
	{
		foreach (NavMapGroup group in elementGroups)
		{
			Godot.Collections.Array<int> allIndexes = [group.FromLeftEntrySelectionIndex, group.FromRightEntrySelectionIndex, group.FromBottomEntrySelectionIndex, group.FromTopEntrySelectionIndex];
			Godot.Collections.Array<int> usedIndexes = [];

			PrepFirstSelectionBoxDraw(group, group.FromLeftEntrySelectionIndex, Vector2.Right, allIndexes, usedIndexes);
			PrepFirstSelectionBoxDraw(group, group.FromRightEntrySelectionIndex, Vector2.Left, allIndexes, usedIndexes);
			PrepFirstSelectionBoxDraw(group, group.FromBottomEntrySelectionIndex, Vector2.Up, allIndexes, usedIndexes);
			PrepFirstSelectionBoxDraw(group, group.FromTopEntrySelectionIndex, Vector2.Down, allIndexes, usedIndexes);
		}
	}

	void PrepFirstSelectionBoxDraw(NavMapGroup group, int directionIndex, Vector2 direction, Godot.Collections.Array<int> allIndexes, Godot.Collections.Array<int> usedIndexes)
	{
		Control element = GetNodeOrNull<Control>(group.ElementsToMap[directionIndex]);
		int foundCount = HowManyTimesIndexInArray(usedIndexes, directionIndex);
		int totalCount = HowManyTimesIndexInArray(allIndexes, directionIndex);

		Color selectedColor = (visualOverride != null) switch
		{
			true => direction switch
			{
				Vector2(0.0f, -1.0f) => visualOverride.groupUpColor,
				Vector2(0.0f, 1.0f) => visualOverride.groupDownColor,
				Vector2(-1.0f, 0.0f) => visualOverride.groupLeftColor,
				Vector2(1.0f, 0.0f) => visualOverride.groupRightColor,
				_ => Colors.Red,
			},

			false => direction switch
			{
				Vector2(0.0f, -1.0f) => groupUpColor,
				Vector2(0.0f, 1.0f) => groupDownColor,
				Vector2(-1.0f, 0.0f) => groupLeftColor,
				Vector2(1.0f, 0.0f) => groupRightColor,
				_ => Colors.Red,
			}
		};
		DrawNinePatchRect(element.GlobalPosition, element.Size, GetSelectionBoxTexture(totalCount, foundCount), ModifyColorAlpha(ModifyColorAlpha(selectedColor, 0.4f), VisualOpacityValue()), 1, 1, RenderingServer.NinePatchAxisMode.Stretch);
		usedIndexes.Add(directionIndex);
	}

	Texture2D GetSelectionBoxTexture(int totalCount, int usedCount)
	{
		Texture2D usedBoxTex = totalCount switch
		{
			2 => usedCount switch
			{
				0 => firstItemHighlightTexRight,
				1 => firstItemHighlightTexLeft,
				_ => null,
			},
			3 => usedCount switch
			{
				0 => firstItemHighlightTexBotRight,
				1 => firstItemHighlightTexBotLeft,
				2 => firstItemHighlightTexTop,
				_ => null,
			},
			4 => usedCount switch
			{
				0 => firstItemHighlightTexBotRight,
				1 => firstItemHighlightTexBotLeft,
				2 => firstItemHighlightTexTopRight,
				3 => firstItemHighlightTexTopLeft,
				_ => null,
			},
			_ => firstItemHighlightTex,
		};
		return usedBoxTex;
	}

	int HowManyTimesIndexInArray(Godot.Collections.Array<int> intArray, int checkedIndex)
	{
		int count = 0;
		if (intArray.Contains(checkedIndex))
		{
			foreach (int index in intArray)
				if (index == checkedIndex) count++;
		}

		return count;
	}

	void CheckStartMapping()
	{
		if (mappingQueued)
		{
			mappingQueued = false;
			MapElements();
		}
	}
	
	public override void _PhysicsProcess(double delta)
    {

		VisibilityToggle();

		if (Engine.IsEditorHint() && !disableAutoUpdate){
			if(checkFrame < 2 && limitUpdateFrames) 
				checkFrame++;
			else
			{
				checkFrame = 0;
				if (AnyGroupsHaveEmpty(false)) return;
				else MoveCheck();
			}

			CheckStartMapping();
		}
	}

	void VisibilityToggle()
	{
		if (!Engine.IsEditorHint() && lockVisibilityToggleAtRuntime) return;

		if (Input.IsPhysicalKeyPressed(altAndToHide) && Input.IsPhysicalKeyPressed(Key.Alt) && !visibilityInputLock)
		{
			visibilityInputLock = true;
			Visible = !Visible;
		}
		else if (!Input.IsPhysicalKeyPressed(altAndToHide) && visibilityInputLock) visibilityInputLock = false;
	}
    
	void MoveCheck()
	{
		// check total count of elements
		int totalElementCount = 0;
		for (int g = 0; g < elementGroups.Length; g++) {
			for (int e = 0; e < elementGroups[g].ElementsToMap.Count; e++) {
				if (GetNodeOrNull<Control>(elementGroups[g].ElementsToMap[e]) == null){ GD.PrintErr($"Element reference list broken at group {g}, element {e}!"); return; }
				else totalElementCount++;
			}
		}
		
		// if counts dont match, reset and rebuild reference
		if (elementPositions.Count != totalElementCount || elementSizes.Count != totalElementCount)
		{
			fullListOfElements = [];
			elementPositions.Clear();
			elementSizes.Clear();

			foreach (NavMapGroup group in elementGroups) {
				foreach (NodePath elementReference in group.ElementsToMap)
					fullListOfElements.Add(GetNodeOrNull<Control>(elementReference));
			}

			foreach (Control node in fullListOfElements) {
				elementPositions.Add(node.GlobalPosition);
				elementSizes.Add(node.Size);
			}
		}

		//check full pile for changes
		for (int i = 0; i < fullListOfElements.Count; i++)
		{
			if (elementPositions[i] != fullListOfElements[i].GlobalPosition || elementSizes[i] != fullListOfElements[i].Size)
			{
				elementPositions[i] = fullListOfElements[i].GlobalPosition;
				elementSizes[i] = fullListOfElements[i].Size;
				QueueRemap();
			}
		}
	}

	public void QueueRemap()
	{
		if (IsReadyToMap()) mappingQueued = true;
	}
	
	public enum NavigationReferenceErrorType {None, Invalid_path_on_deletion, Double_entry}
	public bool TryCheckGenerateNavigationReference(bool forceReset)
	{
		NavigationReferenceErrorType error = NavigationReferenceGeneration(forceReset);
		while(error == NavigationReferenceErrorType.Invalid_path_on_deletion) error = NavigationReferenceGeneration(true);

		return error == NavigationReferenceErrorType.None;
	}

	public NavigationReferenceErrorType NavigationReferenceGeneration(bool forceReset)
	{
		int fullElementCount = 0;
		foreach (NavMapGroup group in elementGroups) fullElementCount += group.ElementsToMap.Count;

		if (navigationReferences.Count != fullElementCount || forceReset)
		{
			GD.Print("Resetting reference resources.");
			navigationReferences.Clear();
			for (int i = 0; i < elementGroups.Length; i++)
			{
				// check for invalid / broken path entries, and remove
				Godot.Collections.Array<int> toBeDeletedInvalidIndex = [];
				for (int e = 0; e < elementGroups[i].ElementsToMap.Count; e++)
				{
					Control currentSelectedNode = GetNodeOrNull<Control>(elementGroups[i].ElementsToMap[e]);
					if (currentSelectedNode == null) {
						GD.PrintErr($"Group {i} element {e} path invalid, and node couldn't be found. Removing entry.");
						toBeDeletedInvalidIndex.Add(e);	
					}
				}
				if(toBeDeletedInvalidIndex.Count > 0)
				{
					for (int e = toBeDeletedInvalidIndex.Count - 1; e > -1; e--) {
						elementGroups[i].RemoveFromElementListWithoutTriggering(toBeDeletedInvalidIndex[e]);
					}
					return NavigationReferenceErrorType.Invalid_path_on_deletion;
				}

				for (int e = 0; e < elementGroups[i].ElementsToMap.Count; e++)
				{
					string addedNodeName = GetNodeOrNull<Control>(elementGroups[i].ElementsToMap[e]).Name;
					if (navigationReferences.ContainsKey(addedNodeName)) 
					{ 
						GD.PrintErr($"Reference dictionary already contains entry with key '{addedNodeName}', please rename group {i} element {e} to with a unique name. Aborting mapping. (This may cause further errors until fixed)"); 
						return NavigationReferenceErrorType.Double_entry; 
					}
					else navigationReferences.Add(addedNodeName, new());
				}
			} 
		}

		Godot.Collections.Array<string> keys = GetNavRefDictionary();
		int fullIndex = 0;
		for (int groupID = 0; groupID < elementGroups.Length; groupID++) {
			for (int e = 0; e < elementGroups[groupID].ElementsToMap.Count; e++)
			{
				navigationReferences[keys[fullIndex]].groupIndex = groupID;
				navigationReferences[keys[fullIndex]].parentMapper ??= this;
				fullIndex++;
			}
		}
		return NavigationReferenceErrorType.None;
	}
	bool AnyGroupsHaveEmpty(bool canForceWarning)
	{
		bool emptyFound = false;
		string type = "";
		int warningParentIndex = -1;
		for (int i = 0; i < elementGroups.Length; i++)
		{
			if (elementGroups[i] == null || elementGroups[i].ElementsToMap.Count <= 0)
			{
				emptyFound = true;
				warningParentIndex = i;
				type = "";
				break;
			}

			else
			{
				for (int e = 0; e < elementGroups[i].ElementsToMap.Count; e++)
				{
					if (elementGroups[i].ElementsToMap[e] == "")
					{
						emptyFound = true;
						warningParentIndex = i;
						type = $", child index {e}";
						break;
					}
				}
			}
		}
		if (emptyFound && (!emptyWarningPrinted || canForceWarning))
		{
			emptyWarningPrinted = true;
			GD.PrintErr($"Empty found in container group index {warningParentIndex}{type}");
		}
		if (!emptyFound && emptyWarningPrinted) emptyWarningPrinted = false;

		return emptyFound;
	}

	void MapElements()
	{
		Position = Vector2.Zero;
		DebugPrint("Starting navigation bake");
		if (AnyGroupsHaveEmpty(true)) return;
		
		//Rebuild custom path reference resources with group ID & origin references
		if (updateType == AutoUpdateTypes.All) {
			if (TryCheckGenerateNavigationReference(false) == false) return;
		}

		//element to element within group
		switch (updateType)
		{
			case AutoUpdateTypes.All:
				ElementNavigationMapping();
				break;
			case AutoUpdateTypes.Visualization:
				MatchToManualAndAddArrows();
				break;
		}

		//group to group, maps even with update set to only visualization
		GenerateGroupBoundingBoxes();
		GroupNavigationMapping();

		//add self to any empty built in focus reference to work around unwanted, unmapped navigation
		SelfToEmpty();
		SetFocusModeToMatchSetting();

		// Since there's currently no custom logic for next/previous
		// I'm simply disabling it for the time being to not break the idea of the groups too much
		DisableNextPrevious();

		QueueRedraw();
	}

	void DisableNextPrevious()
	{
		foreach (string key in GetNavRefDictionary())	
		{
			Control element = GetNode<Control>(navigationReferences[key].origin);
			element.FocusNext = allowBaseGodotNextAndPrevious ? "" : ".";
			element.FocusPrevious = allowBaseGodotNextAndPrevious ? "" : ".";
		}
	}

	void SetFocusModeToMatchSetting()
	{
		foreach (string key in GetNavRefDictionary())
			GetNodeOrNull<Control>(navigationReferences[key].origin).FocusMode = allowBaseGodotFocus ? FocusModeEnum.All : FocusModeEnum.None;
	}

	void MatchToManualAndAddArrows()
	{
		int totalIndex = 0;
		currentWholeIndex = 0;
		Godot.Collections.Array<string> keys = GetNavRefDictionary();
		foreach (NavMapGroup group in elementGroups)
		{
			for (int e = 0; e < group.ElementsToMap.Count; e++)
			{
				Control node = GetNode<Control>(group.ElementsToMap[e]);
				node.FocusNeighborTop = null;
				node.FocusNeighborBottom = null;
				node.FocusNeighborLeft = null;
				node.FocusNeighborRight = null;
				CheckForOutOfGroupReference(totalIndex, group);
				ReApplyReferenceAndCalculateForAlreadyKnownTarget(node, keys[totalIndex]);
				totalIndex++;
			}
		}
	}

	void CheckForOutOfGroupReference(int totalIndex, NavMapGroup group)
	{
		Godot.Collections.Array<string> keys = GetNavRefDictionary();
		foreach (Vector2 direction in directions)
		{
			Control checkedNode = GetNodeOrNull<Control>(GetNavReferencePath(direction, keys[totalIndex]));
			if (checkedNode == null) continue;

			if (!GroupContainsNode(checkedNode, group.ElementsToMap))
				navigationReferences[keys[totalIndex]].SetDirectionReferences(direction, null);
		}
	}

	bool GroupContainsNode(Control comparedNode, Godot.Collections.Array<NodePath> pathPile)
	{
		bool isFound = false;
		foreach (NodePath path in pathPile)
		{
			if(comparedNode == GetNodeOrNull(path)) {
				isFound = true;
				break;
			}
		}
		return isFound;
	}

	void ReApplyReferenceAndCalculateForAlreadyKnownTarget(Control currentOriginNode, string key)
	{
		foreach (Vector2 direction in directions)
		{
			Control target = null;
			switch (direction)
			{
				case Vector2(0.0f, -1.0f): target = GetNodeOrNull<Control>(navigationReferences[key].Up); break;
				case Vector2(0.0f, 1.0f): target = GetNodeOrNull<Control>(navigationReferences[key].Down); break;
				case Vector2(-1.0f, 0.0f): target = GetNodeOrNull<Control>(navigationReferences[key].Left); break;
				case Vector2(1.0f, 0.0f): target = GetNodeOrNull<Control>(navigationReferences[key].Right); break;
			}

			NodePath originToSelected = target != null ? currentOriginNode.GetPathTo(target) : null;
			switch (direction)
			{
				case Vector2(0.0f, -1.0f): currentOriginNode.FocusNeighborTop = originToSelected; break;
				case Vector2(0.0f, 1.0f): currentOriginNode.FocusNeighborBottom = originToSelected; break;
				case Vector2(-1.0f, 0.0f): currentOriginNode.FocusNeighborLeft = originToSelected; break;
				case Vector2(1.0f, 0.0f): currentOriginNode.FocusNeighborRight = originToSelected; break;
			}
		}
	}

	Control[] CreateControlElementArray(NavMapGroup group)
	{
		List<Control> mappable = [];
		foreach (NodePath elementPath in group.ElementsToMap) mappable.Add(GetNode<Control>(elementPath));
		return [.. mappable];
	}

	void ElementNavigationMapping()
	{
		currentWholeIndex = 0;
		Godot.Collections.Array<string> keys = GetNavRefDictionary();

		foreach (NavMapGroup group in elementGroups)
		{
			Control[] mappableElements = CreateControlElementArray(group);
			foreach (Control element in mappableElements)
			{
				Control currentOriginNode = element;
				navigationReferences[keys[currentWholeIndex]].origin = GetPathTo(currentOriginNode);
				DebugPrint(keys[currentWholeIndex] + " -----------------------------------------------------");
				foreach (Vector2 direction in directions)
				{
					DebugPrint(currentOriginNode.Name + " " + PrintDirection(direction));

					ListAllViableTargetPoints(currentOriginNode, direction, mappableElements);

					for (int i = 0; i < pointPositions.Count; i++) {
						if (pointParents[i] == currentOriginNode) continue;
						CalculateComparisonValues(currentOriginNode.GlobalPosition, currentOriginNode.Size, pointPositions[i], direction);
					}
					
					SelectBestDirectionalCandidate();
					SetFinalReferences(currentOriginNode, direction, false, keys[currentWholeIndex]);

					ClearDirectionalCheckListsAndValues();
					DebugPrint("-------------------------------------------------");
				}
				currentWholeIndex++;
			}
		}
	}

	void GroupNavigationMapping()
	{
		//group to group navigation
		foreach (NavMapGroup sourceGroup in elementGroups)
		{
			sourceGroup.ResetGroupDirectionalTargets();

			foreach (Vector2 direction in directions)
			{
				currentWholeIndex = -1;
				ListAllViableGroupTargetPoints(sourceGroup, direction);
				for (int i = 0; i < pointPositions.Count; i++) {
					if (groupPointParents[i] == sourceGroup) continue;
					CalculateComparisonValues(sourceGroup.groupBoundingBoxPosition, sourceGroup.groupBoundingBoxSize, pointPositions[i], direction);
				}
				currentSelected = SelectBestDirectionalGroupCandidate(sourceGroup, direction);
				SetGroupFinalReference(sourceGroup, direction);
				ClearDirectionalCheckListsAndValues();
			}
		}
	}

	Control SelectBestDirectionalGroupCandidate(NavMapGroup sourceGroup, Vector2 direction)
	{
		Control currentBest = null;
		float currentHighestWeight = -9999999f;
		for (int pointIndex = 0; pointIndex < pointPositions.Count; pointIndex++)
		{
			//always false if distance cutoff is set to infinite (-1), and in that case only dependant on angle
			bool cutoffByDistance = distanceCutOff != -1 && distances[pointIndex] > distanceCutOff;
			if (angles[pointIndex] > maximumGroupTargetAngle || cutoffByDistance) continue;

			if (finals[pointIndex] > currentHighestWeight)
			{
				currentHighestWeight = finals[pointIndex];

				sourceGroup.StoreGroupDirectionTarget(direction, GetIndexOfSelectedGroup(groupPointParents[pointIndex]));
				currentBest = GetCorrectElementIndexFromGroup(groupPointParents[pointIndex], direction);
			}
		}

		return currentBest;
	}

	void SetGroupFinalReference(NavMapGroup sourceGroup, Vector2 direction)
	{
		Godot.Collections.Array<string> keys = GetNavRefDictionary();
		for (int e = 0; e < sourceGroup.ElementsToMap.Count; e++)
		{
			//check which reference to start going up from from if index isnt set
			if (currentWholeIndex == -1)
			{
				for (int p = 0; p < navigationReferences.Count; p++)
				{
					if (MatchPathToPathViaNode(navigationReferences[keys[p]].origin, sourceGroup.ElementsToMap[e]))
					{
						currentWholeIndex = p;
						break;
					}
				}
			}
			else //else increment
				currentWholeIndex++;

			//sets selected group to group nav target to each applicable of current source group
			SetFinalReferences(GetNode<Control>(sourceGroup.ElementsToMap[e]), direction, true, keys[currentWholeIndex]);
		}
	}

	int GetIndexOfSelectedGroup(NavMapGroup group)
	{
		for (int i = 0; i < elementGroups.Length; i++)
			if (group == elementGroups[i]) return i;

		return -1;
	}

	void SelfToEmpty()
	{
		foreach (NavMapGroup group in elementGroups)
		{
			Control[] mappableElements = CreateControlElementArray(group);
			foreach (Control element in mappableElements)
			{
				foreach (Vector2 direction in directions)
				{
					switch (direction)
					{
						//up
						case Vector2(0.0f, -1.0f):
							if (element.FocusNeighborTop == null || element.FocusNeighborTop == "")
								element.FocusNeighborTop = ".";
							break;

						//down
						case Vector2(0.0f, 1.0f):
							if (element.FocusNeighborBottom == null || element.FocusNeighborBottom == "")
								element.FocusNeighborBottom = ".";
							break;

						//left
						case Vector2(-1.0f, 0.0f):
							if (element.FocusNeighborLeft == null || element.FocusNeighborLeft == "")
								element.FocusNeighborLeft = ".";
							break;

						//right
						case Vector2(1.0f, 0.0f):
							if (element.FocusNeighborRight == null || element.FocusNeighborRight == "")
								element.FocusNeighborRight = ".";
							break;
					}
				}
			}
		}
	}

	bool MatchPathToPathViaNode(NodePath one, NodePath two)
	{	
		return GetNode<Control>(one) == GetNode<Control>(two);
	}
	
	void ClearDirectionalCheckListsAndValues()
	{
		pointPositions.Clear();
		pointParents.Clear();
		groupPointParents.Clear();
		distances.Clear();
		finals.Clear();
		angles.Clear();
	}

	void ListAllViableTargetPoints(Control currentOriginNode, Vector2 direction, Control[] mappableArray)
	{
		foreach (Control targetElement in mappableArray)
		{
			if (targetElement == currentOriginNode) continue;
		
			Vector2 currentCenter = CalculateCenter(currentOriginNode.GlobalPosition, currentOriginNode.Size);
			Vector2 targetCenter = CalculateCenter(targetElement.GlobalPosition, targetElement.Size);

			if (CheckDirectionHit(direction, currentCenter, targetCenter) && !EdgeBeyondEdge(direction, currentOriginNode.GlobalPosition, currentOriginNode.Size, targetElement.GlobalPosition, targetElement.Size))
			{
				bool generateOnEdge = CheckIfUseEdgeInsteadOfCenter(direction, currentOriginNode.GlobalPosition, currentOriginNode.Size, targetElement.GlobalPosition, targetElement.Size);
				AddNewPointsToLists(targetElement.GlobalPosition, targetElement.Size, targetElement, null, direction, generateOnEdge);
			}
		}
	}

	void ListAllViableGroupTargetPoints(NavMapGroup sourceGroup, Vector2 direction)
	{
		foreach (NavMapGroup targetGroup in elementGroups)
		{
			if (sourceGroup == targetGroup) continue;

			Vector2 currentCenter = CalculateCenter(sourceGroup.groupBoundingBoxPosition, sourceGroup.groupBoundingBoxSize);
			Vector2 targetCenter = CalculateCenter(targetGroup.groupBoundingBoxPosition, targetGroup.groupBoundingBoxSize);

			if (CheckDirectionHit(direction, currentCenter, targetCenter) && !EdgeBeyondEdge(direction, sourceGroup.groupBoundingBoxPosition, sourceGroup.groupBoundingBoxSize, targetGroup.groupBoundingBoxPosition, targetGroup.groupBoundingBoxSize))
			{
				bool generateOnEdge = CheckIfUseEdgeInsteadOfCenter(direction, sourceGroup.groupBoundingBoxPosition, sourceGroup.groupBoundingBoxSize, targetGroup.groupBoundingBoxPosition, targetGroup.groupBoundingBoxSize);
				AddNewPointsToLists(targetGroup.groupBoundingBoxPosition, targetGroup.groupBoundingBoxSize, null, targetGroup, direction, generateOnEdge);
			}
		}
	}

	void AddNewPointsToLists(Vector2 targetPos, Vector2 targetSize, Control currentTargetNode, NavMapGroup currentTargetGroup, Vector2 direction, bool generateOnEdge)
	{
		Vector2 verticalApproachEdge = Vector2.Zero;
		if(direction == Vector2.Up) verticalApproachEdge = new(0f, targetSize.Y);
		else if (direction == Vector2.Down) verticalApproachEdge = Vector2.Zero;

		Vector2 y_centering = new(0f, targetSize.Y / 2.0f);
		Vector2 y_additive = new(targetSize.X / (checkResolution - 1f), 0f);

		Vector2 HorizontalApproachEdge = Vector2.Zero;
		if (direction == Vector2.Left) HorizontalApproachEdge = new (targetSize.X, 0f);
		else if (direction == Vector2.Right) HorizontalApproachEdge = Vector2.Zero;

		Vector2 x_centering = new(targetSize.X / 2.0f, 0f);
		Vector2 x_additive = new(0f, targetSize.Y / (checkResolution - 1f));

		for (int k = 0; k < checkResolution; k++)
		{
			pointPositions.Add(CalculatePointPosition(targetPos, k, direction, generateOnEdge ? verticalApproachEdge : y_centering, generateOnEdge ? HorizontalApproachEdge : x_centering, y_additive, x_additive));

			if(currentTargetNode != null) 
				pointParents.Add(currentTargetNode);

			else if (currentTargetGroup != null) 
				groupPointParents.Add(currentTargetGroup);
		}
	}

	Vector2 CalculatePointPosition(Vector2 position, int index, Vector2 direction, Vector2 y_centering, Vector2 x_centering, Vector2 y_additive, Vector2 x_additive)
	{
		bool isVertical = Mathf.Abs(direction.Y) == 1f;

		Vector2 centering = isVertical ? y_centering : x_centering;
		Vector2 additive = isVertical ? y_additive : x_additive;

		return position + centering + (additive * index);
	}

	Control GetCorrectElementIndexFromGroup(NavMapGroup targetGroup, Vector2 direction)
	{
		Control element = direction switch
        {
            //up
            Vector2(0.0f, -1.0f) => GetNode<Control>(targetGroup.ElementsToMap[targetGroup.FromBottomEntrySelectionIndex]),
            //down
            Vector2(0.0f, 1.0f) => GetNode<Control>(targetGroup.ElementsToMap[targetGroup.FromTopEntrySelectionIndex]),
            //left
            Vector2(-1.0f, 0.0f) => GetNode<Control>(targetGroup.ElementsToMap[targetGroup.FromRightEntrySelectionIndex]),
            //right
            Vector2(1.0f, 0.0f) => GetNode<Control>(targetGroup.ElementsToMap[targetGroup.FromLeftEntrySelectionIndex]),

			//invalid direction
            _ => null,
        };
        return element;
	}

	bool CheckDirectionHit(Vector2 direction, Vector2 current, Vector2 target)
	{
        return direction switch
        {
            //up
            Vector2(0.0f, -1.0f) => current.Y > target.Y,
            //down
            Vector2(0.0f, 1.0f) => current.Y < target.Y,
            //left
            Vector2(-1.0f, 0.0f) => current.X > target.X,
            //right
            Vector2(1.0f, 0.0f) => current.X < target.X,
            _ => false,
        };
    }

	bool EdgeBeyondEdge(Vector2 direction, Vector2 currentPos, Vector2 currentSize, Vector2 targetPos, Vector2 targetSize)
	{
		// if same direction edge of target element is entirely beyond selected directional edge of origin element
		return direction switch
		{
			//up
			Vector2(0.0f, -1.0f) => currentPos.Y <= targetPos.Y,
			//down
			Vector2(0.0f, 1.0f) => currentPos.Y + currentSize.Y >= targetPos.Y + targetSize.Y,
			//left
			Vector2(-1.0f, 0.0f) => currentPos.X <= targetPos.X,
			//right
			Vector2(1.0f, 0.0f) => currentPos.X + currentSize.X >= targetPos.X + targetSize.X,
			_ => false,
		};
	}

	bool OppositeEdgeBeyondEdge(Vector2 direction, Vector2 originPos, Vector2 originSize, Vector2 targetPos, Vector2 targetSize)
	{
		return direction switch
		{
			//up edge is higher than target bottom
			Vector2(0.0f, -1.0f) => originPos.Y <= targetPos.Y + targetSize.Y,
			//down edge is further than target top
			Vector2(0.0f, 1.0f) => originPos.Y + originSize.Y >= targetPos.Y,
			//left edge is further than target right
			Vector2(-1.0f, 0.0f) => originPos.X <= targetPos.X + targetSize.X,
			//right edge is further than target left
			Vector2(1.0f, 0.0f) => originPos.X + originSize.X >= targetPos.X,
			_ => false,
		};
	}

	bool CheckIfUseEdgeInsteadOfCenter(Vector2 direction, Vector2 currentPos, Vector2 currentSize, Vector2 targetPos, Vector2 targetSize)
	{
		// if for instance checking left-direction, if potential target right edge is beyond origin element left edge
		// helps in some edge cases where a more accurate angle but wider obbject is disregarded in favor of a closer, worse angle, just because the center of target is further
		// as the calculation points are then calculated on the target direction edge instead of center
		return direction switch
		{
			//up
			Vector2(0.0f, -1.0f) => currentPos.Y > targetPos.Y + targetSize.Y,
			//down
			Vector2(0.0f, 1.0f) => currentPos.Y + currentSize.Y < targetPos.Y,
			//left
			Vector2(-1.0f, 0.0f) => currentPos.X > targetPos.X + targetSize.X,
			//right
			Vector2(1.0f, 0.0f) => currentPos.X + currentSize.X < targetPos.X,
			_ => false,
		};
	}

	void CalculateComparisonValues(Vector2 originPosition, Vector2 originSize, Vector2 pointPosition, Vector2 direction)
	{
		bool isVertical = direction == Vector2.Down || direction == Vector2.Up;
		Vector2 calculatedCenter = originPosition + (isVertical ? new Vector2(Mathf.Round(originSize.X / (useLeftBias ? 4 : 2)), originSize.Y / 2.0f) : originSize / 2);
		Vector2 fromCurrentToTarget = CalculateRelativeVector(pointPosition, calculatedCenter);
		float dotProduct = direction.Dot(fromCurrentToTarget.Normalized());
		float distance = fromCurrentToTarget.Length();
		float angle = Mathf.RadToDeg(Mathf.Acos(dotProduct));
		angles.Add(angle);
		finals.Add(Mathf.Pow(180.0f - angle, 3.0f) / distance / 10000f);
		distances.Add(distance);
	}
	
	void SelectBestDirectionalCandidate()
	{
		currentSelected = null;
		float currentHighestWeight = 0f;

		for (int i = 0; i < pointPositions.Count; i++)
		{
			bool cutoffByDistance = distanceCutOff != -1 && distances[i] > distanceCutOff;
			if (angles[i] > maximumTargetAngle || cutoffByDistance) continue;

			if (finals[i] > currentHighestWeight || currentSelected == null)
			{
				currentHighestWeight = finals[i];
				currentSelected = pointParents[i];
			}
		}
	}
	
	void SetFinalReferences(Control currentOriginNode, Vector2 direction, bool forGroup, string key)
	{
		NodePath originToSelected = currentSelected == null ? null : currentOriginNode.GetPathTo(currentSelected);
		NodePath thisToSelected = currentSelected == null ? null : GetPathTo(currentSelected);
		
		if(thisToSelected != null && thisToSelected != "" && !forGroup) {
			DebugPrint($"Final selected for {currentOriginNode.Name}: {currentSelected.Name}");
		}
		
		switch (direction)
		{
			//up
			case Vector2(0.0f, -1.0f):
				if (!forGroup || (navigationReferences[key].Up == null && thisToSelected != null))
				{
					navigationReferences[key].SetDirectionReferences(direction, thisToSelected);
					currentOriginNode.FocusNeighborTop = originToSelected;
				}
				break;
				
			//down
			case Vector2(0.0f, 1.0f):
				if (!forGroup || (navigationReferences[key].Down == null && thisToSelected != null))
				{
					navigationReferences[key].SetDirectionReferences(direction, thisToSelected);
					currentOriginNode.FocusNeighborBottom = originToSelected;
				}
				break;

			//left
			case Vector2(-1.0f, 0.0f):
				if (!forGroup || (navigationReferences[key].Left == null && thisToSelected != null))
				{
					navigationReferences[key].SetDirectionReferences(direction, thisToSelected);
					currentOriginNode.FocusNeighborLeft = originToSelected;
				}
				break;

			//right
			case Vector2(1.0f, 0.0f):
				if (!forGroup || (navigationReferences[key].Right == null && thisToSelected != null))
				{
					navigationReferences[key].SetDirectionReferences(direction, thisToSelected);
					currentOriginNode.FocusNeighborRight = originToSelected;
				}
				break;
		}
	}
	
	NodePath GetNavReferencePath(Vector2 direction, string key)
	{
        return direction switch
        {
            //up
            Vector2(0.0f, -1.0f) => navigationReferences[key].Up,
            //down
            Vector2(0.0f, 1.0f) => navigationReferences[key].Down,
            //left
            Vector2(-1.0f, 0.0f) => navigationReferences[key].Left,
            //right
            Vector2(1.0f, 0.0f) => navigationReferences[key].Right,

            _ => null,
        };
    }

	string PrintDirection(Vector2 dir)
	{
        return dir switch
        {
            Vector2(0.0f, -1.0f) => "up",
            Vector2(0.0f, 1.0f) => "down",
            Vector2(-1.0f, 0.0f) => "left",
            Vector2(1.0f, 0.0f) => "right",
            _ => "",
        };
    }
	
	static Vector2 CalculateRelativeVector(Vector2 to, Vector2 from)
	{
		return to - from;
	}

	static Vector2 CalculateCenter(Vector2 pos, Vector2 size)
	{
		return pos + size / 2.0f;
	}

	string GetDirectionLetter(Vector2 direction)
	{
        return direction switch
        {
            Vector2(0.0f, -1.0f) => "U",
            Vector2(0.0f, 1.0f) => "D",
            Vector2(-1.0f, 0.0f) => "L",
            Vector2(1.0f, 0.0f) => "R",
            _ => "",
        };
	}
	
	void DebugPrint(string log){ if(debug) GD.Print(log); }

	bool IsReadyToMap()
	{
		return Name != "" && Name != string.Empty;
	}

	static Color ModifyColorAlpha(Color original, float alpha)
	{
		return new Color(original.R, original.G, original.B, original.A  * alpha);
	}

	public bool IsFullAutoUpdate()
	{
		return updateType == AutoUpdateTypes.All;
	}

	static Vector2 RotateVectorWithAnother(Vector2 rotator, Vector2 toRotate)
	{
		Vector2 rotatedVector = new Vector2(
			 (rotator.X * toRotate.X) + (-rotator.Y * toRotate.Y), //target X
			 (rotator.Y * toRotate.X) + (rotator.X * toRotate.Y) //target Y
			);

		return new Vector2(-rotatedVector.Y, rotatedVector.X);
	}

	float VisualOpacityValue()
	{
		return (visualOverride == null ? opacity : visualOverride.opacity ) / 100f;
	}

	float UsedScalingValue()
	{
		return visualOverride == null ? visualsScalingValue : visualOverride.visualsScalingValue;
	}
}
