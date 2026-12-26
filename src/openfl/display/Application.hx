package openfl.display;

import openfl.utils._internal.Lib;
import openfl.events.Event;
#if lime
import lime.app.Application as LimeApplication;
import lime.ui.WindowAttributes;
#end
#if ((sys || air) && (!flash_doc_gen || air_doc_gen))
import openfl.desktop.NativeApplication;
#end
#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.display.NativeWindow;
import openfl.display.NativeWindowInitOptions;
import openfl.events.InvokeEvent;
#end

/**
	The Application class is a Lime Application instance that uses
	OpenFL Window by default when a new window is created.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.LoaderInfo)
@:access(openfl.display.Window)
#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
@:access(openfl.display.NativeWindowInitOptions)
#end
@:access(openfl.events.Event)
@SuppressWarnings("checkstyle:FieldDocComment")
class Application #if lime extends LimeApplication #end
{
	#if !lime
	public static var current:Application;

	public var meta:Map<String, String>;
	public var window:Window;
	#end

	public function new()
	{
		#if lime
		super();
		#else
		meta = new Map();
		#end

		if (Lib.application == null)
		{
			Lib.application = this;
		}

		#if (!flash && !macro)
		if (Lib.current == null) Lib.current = new MovieClip();
		Lib.current.__loaderInfo = LoaderInfo.create(null);
		Lib.current.__loaderInfo.content = Lib.current;
		#end
	}

	#if lime
	public override function createWindow(attributes:WindowAttributes):Window
	{
		var window = new Window(this, attributes);

		#if (!flash && !macro)
		if (Lib.current.__loaderInfo.width == -1)
		{
			Lib.current.__loaderInfo.width = window.width;
			Lib.current.__loaderInfo.height = window.height;
		}
		#end

		__windows.push(window);
		__windowByID.set(window.id, window);

		window.onClose.add(__onWindowClose.bind(window), false, -10000);

		if (__window == null)
		{
			__window = window;

			window.onActivate.add(onWindowActivate);
			window.onRenderContextLost.add(onRenderContextLost);
			window.onRenderContextRestored.add(onRenderContextRestored);
			window.onDeactivate.add(onWindowDeactivate);
			window.onDropFile.add(onWindowDropFile);
			window.onEnter.add(onWindowEnter);
			window.onExpose.add(onWindowExpose);
			window.onFocusIn.add(onWindowFocusIn);
			window.onFocusOut.add(onWindowFocusOut);
			window.onFullscreen.add(onWindowFullscreen);
			window.onKeyDown.add(onKeyDown);
			window.onKeyUp.add(onKeyUp);
			window.onLeave.add(onWindowLeave);
			window.onMinimize.add(onWindowMinimize);
			window.onMouseDown.add(onMouseDown);
			window.onMouseMove.add(onMouseMove);
			window.onMouseMoveRelative.add(onMouseMoveRelative);
			window.onMouseUp.add(onMouseUp);
			window.onMouseWheel.add(onMouseWheel);
			window.onMove.add(onWindowMove);
			window.onRender.add(render);
			window.onResize.add(onWindowResize);
			window.onRestore.add(onWindowRestore);
			window.onTextEdit.add(onTextEdit);
			window.onTextInput.add(onTextInput);

			onWindowCreate();

			#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
			var initOptions = new NativeWindowInitOptions();
			initOptions.__window = cast __window;
			if (Reflect.hasField(attributes, "transparent")
				&& Reflect.field(attributes, "transparent") == true
				&& Reflect.hasField(attributes, "borderless")
				&& attributes.borderless)
			{
				initOptions.systemChrome = NONE;
				initOptions.transparent = true;
			}
			new NativeWindow(initOptions);
			#end
		}

		onCreateWindow.dispatch(window);

		return window;
	}

	@:noCompletion override public function exec():Int
	{
		#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
		// dispatch the invoke event on the first update that finds a listener:
		// the document class is constructed when the preloader completes, which
		// may be after the first update. AIR also keeps the event until a
		// listener is registered
		var dispatchInvoke:Int->Void = null;
		dispatchInvoke = function(delta:Int):Void
		{
			if (!NativeApplication.nativeApplication.hasEventListener(InvokeEvent.INVOKE))
			{
				return;
			}
			onUpdate.remove(dispatchInvoke);
			var args = Sys.args();
			var cwd = new openfl.filesystem.File(Sys.getCwd());
			var invokeEvent = new openfl.events.InvokeEvent(InvokeEvent.INVOKE, false, false, cwd, args);
			NativeApplication.nativeApplication.dispatchEvent(invokeEvent);
		};
		onUpdate.add(dispatchInvoke);
		#end

		return super.exec();
	}
	#end

	#if (lime >= "8.1.0")
	@:noCompletion override private function __checkForAllWindowsClosed():Void
	{
		if (__windows.length > 0)
		{
			return;
		}
		#if ((sys || air) && (!flash_doc_gen || air_doc_gen))
		if (!NativeApplication.nativeApplication.autoExit)
		{
			return;
		}
		#end
		#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
		#if (openfl_pool_events && !flash)
		var exitingEvent = Event.__pool.get();
		exitingEvent.type = Event.EXITING;
		exitingEvent.cancelable = true;
		#else
		var exitingEvent = new Event(Event.EXITING, false, true);
		#end

		var result = NativeApplication.nativeApplication.dispatchEvent(exitingEvent);

		#if (openfl_pool_events && !flash)
		Event.__pool.release(exitingEvent);
		#end

		if (!result)
		{
			return;
		}
		#end
		super.__checkForAllWindowsClosed();
	}

	@:noCompletion override private function __onModuleExit(code:Int):Void
	{
		if (onExit.canceled)
		{
			return;
		}
		if (Lib.application == this)
		{
			Lib.application = null;
		}
		super.__onModuleExit(code);
	}
	#end
}
