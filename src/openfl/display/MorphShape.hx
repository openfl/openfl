package openfl.display;

#if !flash
/**
	The MorphShape class represents a shape tween on the display list: a shape
	that Flash Professional or Animate changes into another over some frames.
	MorphShape objects come from the authoring tool and cannot be made in code.

	_OpenFL target support:_ OpenFL makes no MorphShape objects itself. The
	class is there for code that asks what type a display object has.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class MorphShape extends DisplayObject
{
	@:noCompletion private function new()
	{
		super();
	}
}
#else
typedef MorphShape = flash.display.MorphShape;
#end
