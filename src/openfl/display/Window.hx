package openfl.display;

import openfl.utils._internal.Lib;
#if lime
import lime.app.Application;
import lime.ui.Window as LimeWindow;
import lime.ui.WindowAttributes;
#end

/**
	The Window class is a Lime Window instance that automatically
	initializes an OpenFL stage for the current window.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.LoaderInfo)
@:access(openfl.display.Stage)
@SuppressWarnings("checkstyle:FieldDocComment")
class Window #if lime extends LimeWindow #end
{
	#if !lime
	public var application:Application;
	@SuppressWarnings("checkstyle:Dynamic") public var context:Dynamic;
	@SuppressWarnings("checkstyle:Dynamic") public var cursor:Dynamic;
	@SuppressWarnings("checkstyle:Dynamic") public var display:Dynamic;
	#if (js && html5)
	public var element(default, null):js.html.Element;
	#end
	public var frameRate:Float;
	public var fullscreen:Bool;
	public var height:Int;
	public var scale:Float;
	public var stage:Stage;
	public var textInputEnabled:Bool;
	public var width:Int;
	#end

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function new(application:Application, attributes:#if lime WindowAttributes #else Dynamic #end)
	{
		#if lime
		super(application, attributes);
		#end

		#if (!flash && !macro)
		#if commonjs
		if (Reflect.hasField(attributes, "stage"))
		{
			stage = Reflect.field(attributes, "stage");
			stage.window = this;
			Reflect.deleteField(attributes, "stage");
		}
		else
		#end
		{
			// Nothing is seen through a background with a color
			var isTransparent = Reflect.hasField(attributes, "transparent") && Reflect.field(attributes, "transparent") == true;
			var hasBackground = Reflect.hasField(attributes.context, "background");
			stage = new Stage(this, isTransparent ? null : (hasBackground ? attributes.context.background : 0xFFFFFF));
		}

		if (Reflect.hasField(attributes, "parameters"))
		{
			try
			{
				stage.loaderInfo.parameters = attributes.parameters;
			}
			catch (e:Dynamic) {}
		}

		stage.__setLogicalSize(attributes.width, attributes.height);

		if (Reflect.hasField(attributes, "resizable") && !attributes.resizable)
		{
			stage.scaleMode = StageScaleMode.SHOW_ALL;
		}

		#if lime
		application.addModule(stage);
		#end
		#else
		stage = Lib.current.stage;

		#if (flash && openfl_flash_strict)
		// Lime sets TOP_LEFT and NO_SCALE on Flash, restore the runtime defaults
		stage.align = "";
		stage.scaleMode = StageScaleMode.SHOW_ALL;
		#end
		#end
	}

	#if lime override #end public function close():Void
	{
		#if lime
		super.close();
		if (onClose.canceled)
		{
			return;
		}
		#end
		if (stage == null)
		{
			// already closed
			return;
		}
		#if (!flash && lime)
		application.removeModule(stage);
		#end
		stage = null;
	}
}
