package openfl.desktop;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.display.BitmapData;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;

/**
	The InteractiveIcon class is the base class for the operating system icons
	associated with applications.

	Use the `icon` property of the NativeApplication object to get an instance
	of the application icon. The icon type will be one of the subclasses of
	InteractiveIcon, either DockIcon on macOS or SystemTrayIcon on Windows and
	Linux.

	You cannot instantiate the InteractiveIcon class directly. Calls to the
	`new InteractiveIcon()` constructor will throw an ArgumentError exception.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
class InteractiveIcon extends Icon
{
	// The one of the bitmaps that is shown
	@:noCompletion private var __bitmap:BitmapData;

	@:noCompletion public function new()
	{
		super();
		__bitmaps = [];
	}

	/**
		The current display width of the icon in pixels.

		Some icon contexts support dynamic sizes. The `width` property indicates
		the width of the icon chosen from the `bitmaps` array for the current
		context. The actual display width may be different if the operating
		system has scaled the icon.
	**/
	public var width(get, never):Int;

	@:noCompletion private function get_width():Int
	{
		return __bitmap != null ? __bitmap.width : 0;
	}

	/**
		The current display height of the icon in pixels.

		Some icon contexts support dynamic sizes. The `height` property
		indicates the height of the icon chosen from the `bitmaps` array for the
		current context. The actual display height may be different if the
		operating system has scaled the icon.
	**/
	public var height(get, never):Int;

	@:noCompletion private function get_height():Int
	{
		return __bitmap != null ? __bitmap.height : 0;
	}

	@:noCompletion private override function get_bitmaps():Array<BitmapData>
	{
		return [for (bitmap in __bitmaps) bitmap.clone()];
	}

	@:noCompletion private override function set_bitmaps(value:Array<BitmapData>):Array<BitmapData>
	{
		if (value == null) throw new TypeError("Error #2007: Parameter bitmaps must be non-null.", 2007);

		for (bitmap in value)
		{
			if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (bitmap, BitmapData) || !bitmap.__isValid)
			{
				throw new ArgumentError("Error #2005: Parameter 0 is of the incorrect type. Should be type BitmapData.", 2005);
			}
		}

		__bitmaps = [for (bitmap in value) bitmap.clone()];
		__bitmap = __getClosest(__getSize());
		__updateBitmap();

		return value;
	}

	@:noCompletion private function __getClosest(size:Float):BitmapData
	{
		var closest:BitmapData = null;
		var closestDistance = 0.0;

		for (bitmap in __bitmaps)
		{
			var distance = Math.abs(bitmap.width - size) + Math.abs(bitmap.height - size);

			if (closest == null || distance < closestDistance)
			{
				closest = bitmap;
				closestDistance = distance;
			}
		}

		return closest;
	}

	// The size the system shows the icon in
	@:noCompletion private function __getSize():Float
	{
		return 16;
	}

	@:noCompletion private function __updateBitmap():Void {}
}
#else
#if air
typedef InteractiveIcon = flash.desktop.InteractiveIcon;
#end
#end
