package;

#if lime_cffi
import lime.graphics.RenderContext;
import lime.ui.Window;
import openfl.display.Stage;
import openfl.display.Stage3D;
import openfl.display3D.Context3D;
import openfl.display3D.textures.TextureBase;

/**
	A `Context3D` with its own window and stage that aren't there, and an `OpenGLStub` that notes what it calls. What
	the first context finds out about OpenGL is put back by `end()`.
**/
@:access(lime.graphics.RenderContext)
@:access(lime.ui.Window)
@:access(openfl.display.Stage)
@:access(openfl.display.Stage3D)
@:access(openfl.display3D.Context3D)
@:access(openfl.display3D.textures.TextureBase)
class Context3DStub
{
	public var context(default, null):Context3D;
	public var gl(default, null):OpenGLStub;
	public var stage(default, null):Stage;

	private var previousStage:Stage;
	private var values:Array<{owner:Class<Dynamic>, name:String, value:Dynamic}> = [];

	// With a Stage3D, or for the display list without one
	public function new(isStage3D:Bool = true, scale:Float = 1)
	{
		for (name in ["__driverInfo", "__glDepthStencil", "__glMaxTextureMaxAnisotropy", "__glMaxViewportDims", "__glTextureMaxAnisotropy"])
		{
			keep(Context3D, name);
		}
		for (name in Type.getClassFields(TextureBase))
		{
			if (!Reflect.isFunction(Reflect.field(TextureBase, name))) keep(TextureBase, name);
		}

		gl = new OpenGLStub();
		var renderContext:RenderContext = Type.createEmptyInstance(RenderContext);
		renderContext.webgl = cast gl;
		renderContext.version = "2.1";
		renderContext.type = OPENGL;

		var window:Window = Type.createEmptyInstance(Window);
		window.context = renderContext;
		window.__scale = scale;
		window.__width = 100;
		window.__height = 100;

		stage = Type.createEmptyInstance(Stage);
		stage.window = window;
		previousStage = Stage.__contextStage;
		Stage.__contextStage = stage;

		context = new Context3D(stage, null, isStage3D ? Type.createEmptyInstance(Stage3D) : null);
		gl.calls = [];
	}

	private function keep(owner:Class<Dynamic>, name:String):Void
	{
		values.push({owner: owner, name: name, value: Reflect.field(owner, name)});
	}

	public function end():Void
	{
		for (value in values)
		{
			Reflect.setField(value.owner, value.name, value.value);
		}
		Stage.__contextStage = previousStage;
	}
}
#end
