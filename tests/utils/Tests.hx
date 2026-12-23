import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new AMFTest());
		runner.addCase(new ByteArrayAtomicTest());
		runner.addCase(new ByteArrayTest());
		runner.addCase(new CharacterSetTest());
		runner.addCase(new CompressionAlgorithmTest());
		runner.addCase(new DictionaryTest());
		runner.addCase(new EndianTest());
		runner.addCase(new JSONTest());
		runner.addCase(new LibTest());
		runner.addCase(new MemoryTest());
		runner.addCase(new NamespaceTest());
		runner.addCase(new ObjectTest());
		runner.addCase(new ProxyTest());
		runner.addCase(new QNameTest());
		runner.addCase(new RegExpCorpusTest());
		runner.addCase(new RegExpStringTest());
		runner.addCase(new RegExpTest());
		runner.addCase(new TimerEventTest());
		runner.addCase(new TimerTest());
		runner.addCase(new VectorTest());
		// runner.addCase(new TimerAsyncTest());
		Report.create(runner);
		runner.run();
	}
}
