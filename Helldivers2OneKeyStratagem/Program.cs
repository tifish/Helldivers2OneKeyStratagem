using Avalonia;
using JeekTools.Update;

namespace Helldivers2OneKeyStratagem;

class Program
{
    // Initialization code. Don't use any Avalonia, third-party APIs or any
    // SynchronizationContext-reliant code before AppMain is called: things aren't initialized
    // yet and stuff might break.
    [STAThread]
    public static int Main(string[] args)
    {
        if (
            SelfUpdateApplier.TryHandleApplyUpdate(
                args,
                out var applyExitCode,
                isPayloadFile: AutoUpdate.IsUpdatePayloadFile,
                targetExeName: "Helldivers2OneKeyStratagem.exe"
            )
        )
            return applyExitCode;

        AutoUpdate.CleanUp();
        BuildAvaloniaApp().StartWithClassicDesktopLifetime(args);
        return 0;
    }

    // Avalonia configuration, don't remove; also used by visual designer.
    public static AppBuilder BuildAvaloniaApp()
    {
        return AppBuilder.Configure<App>().UsePlatformDetect().WithInterFont().LogToTrace();
    }
}
