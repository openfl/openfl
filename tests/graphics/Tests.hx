import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new CapsStyleTest());
		#if !flash
		runner.addCase(new DrawCommandBufferTest());
		#end
		runner.addCase(new GradientTypeTest());
		runner.addCase(new GraphicsBitmapFillTest());
		runner.addCase(new GraphicsDrawTest());
		runner.addCase(new GraphicsEndFillTest());
		runner.addCase(new GraphicsGradientFillTest());
		runner.addCase(new GraphicsHitTestTest());
		runner.addCase(new GraphicsPathCommandTest());
		runner.addCase(new GraphicsPathTest());
		runner.addCase(new GraphicsPathWindingTest());
		runner.addCase(new GraphicsShaderFillTest());
		runner.addCase(new GraphicsSolidFillTest());
		runner.addCase(new GraphicsStrokeTest());
		runner.addCase(new GraphicsTest());
		runner.addCase(new InterpolationMethodTest());
		runner.addCase(new JointStyleTest());
		runner.addCase(new LineScaleModeTest());
		#if (!flash && lime_cairo)
		runner.addCase(new SoftwareBitmapSurfaceTest());
		#end
		runner.addCase(new SpreadMethodTest());
		runner.addCase(new TriangleCullingTest());
		Report.create(runner);
		runner.run();
	}
}
