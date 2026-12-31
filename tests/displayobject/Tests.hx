import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new AlphaMaskTest());
		runner.addCase(new CachedColorTest());
		runner.addCase(new BitmapTest());
		runner.addCase(new BlendModeRenderTest());
		runner.addCase(new BlendModeTest());
		runner.addCase(new BroadcastEventTest());
		runner.addCase(new DisplayObjectContainerTest());
		runner.addCase(new DisplayObjectTest());
		runner.addCase(new DisplayObject3DTest());
		runner.addCase(new ClickTest());
		runner.addCase(new DisplayObject3DDrawTest());
		runner.addCase(new DisplayObject3DRenderTest());
		runner.addCase(new DisplayObjectRenderTest());
		runner.addCase(new DisplayObjectProjectionTest());
		#if !flash
		runner.addCase(new DragTest());
		runner.addCase(new DrawCommandTest());
		#end
		runner.addCase(new FocusEventTest());
		runner.addCase(new HitTestPointTest());
		runner.addCase(new InteractiveObjectTest());
		#if (haxe4 && !(flash || html5))
		runner.addCase(new MacroTest());
		#end
		runner.addCase(new MorphShapeTest());
		runner.addCase(new MouseOverTest());
		runner.addCase(new MouseTargetTest());
		runner.addCase(new PixelSnappingTest());
		runner.addCase(new Plane3DTest());
		runner.addCase(new ScrollRectFilterTest());
		runner.addCase(new ShapeTest());
		runner.addCase(new SimpleButtonStateTest());
		runner.addCase(new SpriteTest());
		runner.addCase(new TabOrderTest());
		runner.addCase(new TextureMemoryTest());
		runner.addCase(new TurnedSizeTest());
		Report.create(runner);
		runner.run();
	}
}
