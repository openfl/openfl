import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if (!flash || air)
		runner.addCase(new FileReferenceUploadTest());
		#end
		runner.addCase(new HTTPStatusEventTest());
		#if (!flash || air)
		runner.addCase(new LoaderHTTPStatusTest());
		#end
		#if !flash
		runner.addCase(new NetConnectionCallTest());
		#end
		#if !js
		runner.addCase(new NetConnectionServerTest());
		#end
		runner.addCase(new NetConnectionTest());
		runner.addCase(new NetStatusEventTest());
		#if (!flash || air)
		runner.addCase(new URLLoaderServerTest());
		runner.addCase(new URLRequestAuthenticateTest());
		#end
		runner.addCase(new URLRequestHeaderTest());
		runner.addCase(new URLRequestMethodTest());
		runner.addCase(new URLRequestTest());
		runner.addCase(new URLVariablesTest());
		Report.create(runner);
		runner.run();
	}
}
