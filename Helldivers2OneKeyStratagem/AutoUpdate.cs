using System.Reflection;
using JeekTools.Update;

namespace Helldivers2OneKeyStratagem;

public static class AutoUpdate
{
    public const string GitHubRepo = "tifish/Helldivers2OneKeyStratagem";
    public const string CnbRepo = "tifish-dev/Helldivers2OneKeyStratagem";
    public const string ReleaseTag = "latest";
    public const string ManifestFileName = "latest.json";
    public const string PackageFileName = "Helldivers2OneKeyStratagem-win-x64.zip";

    private static readonly string[] PreservedPrefixes = ["settings/", "logs/"];

    private static readonly bool IsDebugBuild =
#if DEBUG
        true;
#else
        false;
#endif

    private static readonly string LocalAppRoot = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "Helldivers2OneKeyStratagem"
    );

    public static string UpdateRoot { get; } = Path.Combine(LocalAppRoot, "Update");

    public static string PreferredSourceCachePath { get; } =
        Path.Combine(LocalAppRoot, "update-source.json");

    public static int LocalCommitCount { get; } = UpdateVersion.ReadEntryAssemblyMajor();

    public static DateTimeOffset? BuildTime { get; } =
        UpdateVersion.ReadBuildTime(Assembly.GetEntryAssembly());

    public static string? BuildTimeText { get; } = UpdateVersion.FormatBuildTime(BuildTime);

    public static string DisplayVersion { get; } =
        UpdateVersion.FormatVersionDisplay(LocalCommitCount, BuildTime);

    public static string DownloadUrl { get; private set; } = "";
    public static int RemoteCommitCount { get; private set; }
    public static string FailureReason { get; private set; } = "";

    private static readonly AppUpdateClient DefaultClient = CreateClient(disableMirror: false);
    private static readonly AppUpdateClient DirectClient = CreateClient(disableMirror: true);

    private static UpdateCheckResult? _lastCheck;

    private static AppUpdateClient CreateClient(bool disableMirror)
    {
        var sources = UpdateSources.ForGitHubAndCnb(
            githubRepo: GitHubRepo,
            cnbRepo: CnbRepo,
            releaseTag: ReleaseTag,
            manifestFileName: ManifestFileName,
            packageFileName: PackageFileName
        );
        if (disableMirror)
        {
            sources = sources
                .Where(s =>
                    string.Equals(
                        s.Name,
                        UpdateSources.GitHubName,
                        StringComparison.OrdinalIgnoreCase
                    )
                )
                .ToArray();
        }

        return new AppUpdateClient(
            new UpdateOptions
            {
                Sources = sources,
                AppExeName = "Helldivers2OneKeyStratagem.exe",
                StagingRoot = UpdateRoot,
                PreferredSourceCachePath = PreferredSourceCachePath,
                UserAgent = $"Helldivers2OneKeyStratagem/{LocalCommitCount}",
                Disabled = IsDebugBuild,
            }
        );
    }

    private static AppUpdateClient ActiveClient =>
        Settings.DisableMirrorDownload ? DirectClient : DefaultClient;

    public static bool IsUpdatePayloadFile(string relativePath)
    {
        var normalized = relativePath.Replace('\\', '/').TrimStart('/');
        foreach (var prefix in PreservedPrefixes)
        {
            if (normalized.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                return false;
        }

        return true;
    }

    public static void CleanUp() => DefaultClient.CleanUp(AppSettings.ExeDirectory);

    public static async Task<bool> HasUpdate(CancellationToken cancellationToken = default)
    {
        try
        {
            DownloadUrl = "";
            RemoteCommitCount = 0;
            FailureReason = "";
            _lastCheck = null;

            if (IsDebugBuild || LocalCommitCount <= 0)
                return false;

            var result = await ActiveClient
                .CheckAsync(allowDevCheck: false, cancellationToken)
                .ConfigureAwait(false);
            if (result is null)
            {
                RemoteCommitCount = LocalCommitCount;
                return false;
            }

            _lastCheck = result;
            RemoteCommitCount = result.Manifest.Version;
            DownloadUrl = result.ManifestSource.PackageUrl;
            return true;
        }
        catch (Exception ex)
        {
            FailureReason = ex.Message;
            return false;
        }
    }

    public static async Task<bool> Update(
        bool hideMainWindow,
        CancellationToken cancellationToken = default
    )
    {
        try
        {
            FailureReason = "";
            if (IsDebugBuild || _lastCheck is not { } check)
                return false;

            if (!SelfUpdateApplier.IsDirectoryWritable(AppSettings.ExeDirectory))
            {
                FailureReason = $"Program directory is not writable: {AppSettings.ExeDirectory}";
                return false;
            }

            var (stagedExe, chosenSource) = await ActiveClient
                .DownloadAndStageAsync(check, progress: null, cancellationToken)
                .ConfigureAwait(false);
            DownloadUrl = chosenSource.PackageUrl;

            ActiveClient.LaunchApplyUpdate(stagedExe, AppSettings.ExeDirectory);
            await MainViewModel.Instance.ExitApplication();
            return true;
        }
        catch (Exception ex)
        {
            FailureReason = ex.Message;
            return false;
        }
    }
}
