package cmd

import (
	"io"
	"os"
	"path/filepath"
	"testing"

	"github.com/aldinokemal/go-whatsapp-web-multidevice/config"
	"github.com/gofiber/fiber/v3"
	"github.com/stretchr/testify/require"
)

func TestBundledUIOverridesOldCacheAndRemoteUpdates(t *testing.T) {
	prevEnabled, prevAuto := config.AppUIEnabled, config.AppUIAutoUpdate
	prevBundle, prevCache, prevPin := config.AppUIBundledFile, config.PathUICache, config.AppUIAssetSHA256
	t.Cleanup(func() {
		config.AppUIEnabled, config.AppUIAutoUpdate = prevEnabled, prevAuto
		config.AppUIBundledFile, config.PathUICache, config.AppUIAssetSHA256 = prevBundle, prevCache, prevPin
	})
	config.AppUIEnabled, config.AppUIAutoUpdate = true, true
	config.PathUICache, config.AppUIBundledFile = t.TempDir(), filepath.Join(t.TempDir(), "index.html")
	config.AppUIAssetSHA256 = ""
	cached := []byte("<html>original</html>")
	bundled := []byte("<html lang=\"pt-BR\">Configurações</html>")
	require.NoError(t, os.WriteFile(filepath.Join(config.PathUICache, "index.html"), cached, 0o644))
	require.NoError(t, os.WriteFile(config.AppUIBundledFile, bundled, 0o644))

	app := fiber.New()
	registerUIRoute(app, t.Context())
	resp := mustGet(t, app, "/")
	require.Equal(t, fiber.StatusOK, resp.StatusCode)
	body, err := io.ReadAll(resp.Body)
	require.NoError(t, err)
	require.Equal(t, bundled, body)
	require.NotEmpty(t, resp.Header.Get(fiber.HeaderETag))
	current, err := os.ReadFile(filepath.Join(config.PathUICache, "index.html"))
	require.NoError(t, err)
	require.Equal(t, cached, current)
}
