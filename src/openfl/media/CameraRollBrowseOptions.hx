package openfl.media;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.geom.Rectangle;

/**
	The CameraRollBrowseOptions class says how large and where to show what
	`CameraRoll.browseForImage()` opens, on devices that show it as a window.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CameraRollBrowseOptions
{
	/**
		The height of the window, in pixels of the stage.
	**/
	public var height:Float = 0;

	/**
		The part of the stage that the user touched to open the window, which it
		is shown next to.
	**/
	public var origin:Rectangle = new Rectangle();

	/**
		The width of the window, in pixels of the stage.
	**/
	public var width:Float = 0;

	/**
		Creates a CameraRollBrowseOptions object.
	**/
	public function new() {}
}
#else
#if air
typedef CameraRollBrowseOptions = flash.media.CameraRollBrowseOptions;
#end
#end
