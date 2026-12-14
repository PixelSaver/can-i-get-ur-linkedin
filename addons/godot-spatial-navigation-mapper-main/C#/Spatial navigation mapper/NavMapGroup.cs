using Godot;
using System;
using System.Data;

[GlobalClass]
[Tool]
public partial class NavMapGroup : Resource
{
    public NavMapper parentMapper;

    // Array of all elements considered part of this group and used for mapping navigation
    [Export] public Godot.Collections.Array<NodePath> ElementsToMap
    {
        get { return elementsToMap; }
        set
        {
            if(parentMapper == null) { elementsToMap = value; return; }
            else
            {
                if (!parentMapper.IsFullAutoUpdate()) {
                    GD.PrintErr(parentMapper.Name + " update mode set to visualization only, cannot modify element list.");
                    return;
                }
                bool newIsLarger = elementsToMap.Count < value.Count;
                elementsToMap = value;
                CheckEntryIndexLimits();

                if(newIsLarger)
                    parentMapper.QueueRemap();
                else
                {
                    if (parentMapper.TryCheckGenerateNavigationReference(true))
                        parentMapper.QueueRemap();
                }
            }
        }
    }
    Godot.Collections.Array<NodePath> elementsToMap = [];
    
    [ExportGroup("Entry selection indexes")]
    // Index of element selected when group is entered from another group from above this group
    [Export] public int FromTopEntrySelectionIndex
    {
        get { return fromTopEntrySelectionIndex; }
        set { fromTopEntrySelectionIndex = value; CheckEntryIndexLimits(); }
    }
    int fromTopEntrySelectionIndex;

    // Index of element selected when group is entered from another group from the left of this group
    [Export] public int FromLeftEntrySelectionIndex
    {
        get { return fromLeftEntrySelectionIndex; }
        set { fromLeftEntrySelectionIndex = value; CheckEntryIndexLimits(); }
    }
    int fromLeftEntrySelectionIndex;

    // Index of element selected when group is entered from another group from the right of this group
    [Export] public int FromRightEntrySelectionIndex
    {
        get { return fromRightEntrySelectionIndex; }
        set { fromRightEntrySelectionIndex = value; CheckEntryIndexLimits(); }
    }
    int fromRightEntrySelectionIndex;

    // Index of element selected when group is entered from another group from below this group
    [Export] public int FromBottomEntrySelectionIndex
    {
        get { return fromBottomEntrySelectionIndex; }
        set { fromBottomEntrySelectionIndex = value; CheckEntryIndexLimits(); }
    }
    int fromBottomEntrySelectionIndex;

    [ExportGroup("Reference values")]
    // Virtual 'position' of this group's container box used for group-to-group calculations
    [Export] public Vector2 groupBoundingBoxPosition;
    // Virtual 'size' of this group's container box used for group-to-group calculations
    [Export] public Vector2 groupBoundingBoxSize;
    // stored group index of group-to-group target when moving up (-1 is null)
    [Export] public int directionalGroupTargetIndexUp = -1;
    // stored group index of group-to-group target when moving left (-1 is null)
    [Export] public int directionalGroupTargetIndexLeft = -1;
    // stored group index of group-to-group target when moving right (-1 is null)
    [Export] public int directionalGroupTargetIndexRight = -1;
    // stored group index of group-to-group target when moving down (-1 is null)
    [Export] public int directionalGroupTargetIndexBottom = -1;
    
    void CheckEntryIndexLimits()
    {
        if(elementsToMap.Count <= 0) return;

        fromLeftEntrySelectionIndex = Math.Clamp(fromLeftEntrySelectionIndex, 0, elementsToMap.Count - 1);
        fromRightEntrySelectionIndex = Math.Clamp(fromRightEntrySelectionIndex, 0, elementsToMap.Count - 1);
        fromBottomEntrySelectionIndex = Math.Clamp(fromBottomEntrySelectionIndex, 0, elementsToMap.Count - 1);
        fromTopEntrySelectionIndex = Math.Clamp(fromTopEntrySelectionIndex, 0, elementsToMap.Count - 1);
        parentMapper?.QueueRemap();
    }

    public void RemoveFromElementListWithoutTriggering(int targetIndex)
    {
        elementsToMap.RemoveAt(targetIndex);
    }
    
    public void StoreGroupDirectionTarget(Vector2 direction, int targetGroupIndex)
    {
        switch (direction)
        {
            case Vector2(0.0f, -1.0f): directionalGroupTargetIndexUp = targetGroupIndex; break;
            case Vector2(0.0f, 1.0f): directionalGroupTargetIndexBottom = targetGroupIndex; break;
            case Vector2(-1.0f, 0.0f): directionalGroupTargetIndexLeft = targetGroupIndex; break;
            case Vector2(1.0f, 0.0f): directionalGroupTargetIndexRight = targetGroupIndex; break;
        }
    }

    public void ResetGroupDirectionalTargets()
    {
        directionalGroupTargetIndexUp = -1;
        directionalGroupTargetIndexBottom = -1;
        directionalGroupTargetIndexLeft = -1;
        directionalGroupTargetIndexRight = -1;
    }
}
