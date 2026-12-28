import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new ArgumentErrorTest());
		runner.addCase(new AsyncErrorEventTest());
		runner.addCase(new DefinitionErrorTest());
		runner.addCase(new EOFErrorTest());
		runner.addCase(new ErrorEventTest());
		runner.addCase(new ErrorTest());
		runner.addCase(new EvalErrorTest());
		runner.addCase(new IllegalOperationErrorTest());
		runner.addCase(new InvalidSWFErrorTest());
		runner.addCase(new IOErrorEventTest());
		runner.addCase(new IOErrorTest());
		runner.addCase(new MemoryErrorTest());
		#if (!flash || air)
		runner.addCase(new PermissionErrorTest());
		#end
		runner.addCase(new RangeErrorTest());
		runner.addCase(new ReferenceErrorTest());
		runner.addCase(new ScriptTimeoutErrorTest());
		runner.addCase(new SecurityErrorTest());
		runner.addCase(new StackOverflowErrorTest());
		runner.addCase(new SyntaxErrorTest());
		runner.addCase(new TypeErrorTest());
		runner.addCase(new UninitializedErrorTest());
		runner.addCase(new URIErrorTest());
		runner.addCase(new VerifyErrorTest());
		Report.create(runner);
		runner.run();
	}
}
