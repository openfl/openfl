package openfl.utils._internal;

#if !flash
import openfl.Lib;
import openfl.events.Event;
#if lime
import lime.app.Application;
#end

/**
	Calls functions in every frame, for what comes from other threads.
	`Event.ENTER_FRAME` alone does so only while the main window is open:
	`Lib.current` stays on the stage of that one, and a stage sends the event as
	its window is drawn. The application goes on with other windows, or without
	any.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.Stage)
@:access(openfl.events.UncaughtErrorEvents)
@SuppressWarnings("checkstyle:FieldDocComment")
class FrameLoop
{
	#if lime
	private static var application:Application;
	#end
	private static var methods:Array<Void->Void> = [];

	/**
		Calls the function from now on, which may be more than once in a frame.
	**/
	public static function add(method:Void->Void):Void
	{
		methods.push(method);
		if (methods.length > 1) return;
		#if lime
		application = Application.current;
		if (application != null) application.onUpdate.add(application_onUpdate);
		#end
		// Without an application, as in a test, this is all there is
		Lib.current.addEventListener(Event.ENTER_FRAME, current_onEnterFrame);
	}

	public static function remove(method:Void->Void):Void
	{
		for (i in 0...methods.length)
		{
			if (!Reflect.compareMethods(methods[i], method)) continue;
			methods.splice(i, 1);
			break;
		}
		if (methods.length > 0) return;
		#if lime
		if (application != null) application.onUpdate.remove(application_onUpdate);
		application = null;
		#end
		Lib.current.removeEventListener(Event.ENTER_FRAME, current_onEnterFrame);
	}

	private static function callAll():Void
	{
		// One of them may remove itself, or another one
		for (method in methods.copy())
		{
			if (methods.indexOf(method) != -1) method();
		}
	}

	// Event Handlers
	#if lime
	private static function application_onUpdate(deltaTime:Int):Void
	{
		var stage = Lib.current.stage;
		if (stage == null || !stage.__uncaughtErrorEvents.__enabled)
		{
			callAll();
			return;
		}
		try
		{
			callAll();
		}
		catch (e:Dynamic)
		{
			stage.__handleError(e);
		}
	}
	#end

	private static function current_onEnterFrame(event:Event):Void
	{
		callAll();
	}
}
#end
