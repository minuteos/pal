// The USART gate's payload (eng/check-usart.sh): what USART2 receives goes out again.
using System.Threading.Tasks;
using MinuteOS;
using MinuteOS.Attributes;

public class Program
{
    static readonly Program inst = new Program();
    static readonly Usart port = new Usart(USARTRegs.USART2);
    static readonly Pipe input = new Pipe();
    static readonly Pipe output = new Pipe();
    static uint overruns;       // read out of RAM by the gate

    [Handler(Vec.Irq0 + USARTRegs.USART2_IRQ)] public static void Usart2Handler() { port.OnInterrupt(); }

    async Task Rx() { PipeWriter to = new PipeWriter(input); await port.Receive(to); }
    async Task Tx() { PipeReader from = new PipeReader(output); await port.Transmit(from); }

    async Task Turn()
    {
        PipeReader r = new PipeReader(input);
        PipeWriter w = new PipeWriter(output);
        while (await r.Require(1) != 0)
        {
            if (await r.MoveTo(w, r.Available) == 0) break;
            overruns = port.Overruns;
        }
    }

    public static void Main()
    {
        port.Open(72000000 / 115200);
        Nvic.Enable(USARTRegs.USART2_IRQ);
        KernelTask.Run(inst, inst.Rx);
        KernelTask.Run(inst, inst.Tx);
        KernelTask.Run(inst, inst.Turn);
        Kernel.Run();
    }
}
