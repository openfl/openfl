package openfl.desktop;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	The NativeWindowIcon class represents the icon of a native window. No window
	gives access to its icon in AIR, so such an object is not of any use there
	either.
**/
class NativeWindowIcon extends InteractiveIcon
{
	/**
		Creates a new NativeWindowIcon object, that belongs to no window.
	**/
	public function new()
	{
		super();
		__bitmaps = null;
	}
}
#else
#if air
typedef NativeWindowIcon = flash.desktop.NativeWindowIcon;
#end
#end
