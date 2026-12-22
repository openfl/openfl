package openfl.media._internal;

#if !flash
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.media.StageVideo;

/**
	What a stage draws behind all else: its StageVideo objects that show
	something, from the one at the back to the one in front. It has the stage as
	its parent and is not among the children of that, so nothing finds it on the
	display list.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.media.StageVideo)
@SuppressWarnings("checkstyle:FieldDocComment")
class StageVideoLayer extends Sprite
{
	public var isEmpty(get, never):Bool;

	private var __stageVideos:Array<StageVideo> = [];

	public function new(stage:Stage)
	{
		super();
		parent = stage;
		__setStageReference(stage);
	}

	public function add(stageVideo:StageVideo):Void
	{
		__stageVideos.push(stageVideo);
		addChild(stageVideo.__frame);
		sort();
	}

	public function remove(stageVideo:StageVideo):Void
	{
		__stageVideos.remove(stageVideo);
		removeChild(stageVideo.__frame);
	}

	public function sort():Void
	{
		__stageVideos.sort(function(a, b)
		{
			return a.depth != b.depth ? (a.depth < b.depth ? -1 : 1) : a.__index - b.__index;
		});

		for (i in 0...__stageVideos.length)
		{
			setChildIndex(__stageVideos[i].__frame, i);
		}
		__setRenderDirty();
	}

	private override function __enterFrame(deltaTime:Int):Void
	{
		super.__enterFrame(deltaTime);

		// Its listeners may show and remove others
		for (stageVideo in __stageVideos.copy())
		{
			stageVideo.__update();
		}
	}

	// Get & Set Methods
	private function get_isEmpty():Bool
	{
		return __stageVideos.length == 0;
	}
}
#end
