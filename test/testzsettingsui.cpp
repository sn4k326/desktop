// Only for the test build of the fork: clicks through the new settings and takes pictures
#include "gui/generalsettings.h"
#include "libsync/configfile.h"
#include "testutils/testutils.h"

#include <QApplication>
#include <QQuickItem>
#include <QQuickWidget>
#include <QTest>

using namespace OCC;
using namespace Qt::Literals::StringLiterals;

namespace {
QList<QQuickItem *> allItems(QQuickItem *root)
{
    QList<QQuickItem *> out;
    for (auto *child : root->childItems()) {
        out << child << allItems(child);
    }
    return out;
}
}

class TestZSettingsUi : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void testSettings()
    {
        const QString out = qEnvironmentVariable("UI_OUT");
        TestUtils::folderMan();
        GeneralSettings settings;
        settings.resize(900, 900);
        settings.show();
        QVERIFY(QTest::qWaitForWindowExposed(&settings));
        auto *quick = settings.findChild<QQuickWidget *>();
        QVERIFY(quick);
        const auto shot = [&](const QString &name) {
            QTest::qWait(500);
            settings.grab().save(out + u'/' + name);
        };
        const auto byText = [&](const QString &text) -> QQuickItem * {
            for (auto *item : allItems(quick->rootObject())) {
                if (item->property("text").toString() == text && item->property("checked").isValid()) {
                    return item;
                }
            }
            return nullptr;
        };
        const auto click = [&](QQuickItem *item) {
            const auto pos = item->mapToScene({12, item->height() / 2}).toPoint();
            QTest::mouseClick(quick, Qt::LeftButton, {}, pos);
            QTest::qWait(200);
        };
        shot(u"1-off.png"_s);
        QCOMPARE(ConfigFile().releasePolicy().isEnabled(), false);

        auto *unchanged = byText(u"Free up space of files not changed for"_s);
        auto *large = byText(u"Free up files larger than"_s);
        QVERIFY(unchanged && large);
        click(large); // disabled, must do nothing
        QCOMPARE(ConfigFile().releasePolicy().largeFileSize, 0);
        click(unchanged);
        QVERIFY(ConfigFile().releasePolicy().isEnabled());
        QCOMPARE(ConfigFile().releasePolicy().maxAge.count(), 30);
        QCOMPARE(ConfigFile().releasePolicy().largeFileSize, 0);
        shot(u"2-on.png"_s);
        click(large);
        QCOMPARE(ConfigFile().releasePolicy().largeFileSize, 1000 * 1000 * 1000);
        QCOMPARE(ConfigFile().releasePolicy().maxAgeLarge.count(), 10);

        QList<QQuickItem *> combos;
        for (auto *item : allItems(quick->rootObject())) {
            if (item->property("days").isValid() && item->property("choices").isValid()) {
                combos << item;
            }
        }
        QCOMPARE(combos.size(), 2);
        combos[0]->forceActiveFocus();
        QTest::keyClick(quick, Qt::Key_Up);
        QCOMPARE(ConfigFile().releasePolicy().maxAge.count(), 20);
        combos[1]->forceActiveFocus();
        QTest::keyClick(quick, Qt::Key_Down);
        QCOMPARE(ConfigFile().releasePolicy().maxAgeLarge.count(), 15);
        shot(u"3-changed.png"_s);

        click(unchanged);
        QVERIFY(!ConfigFile().releasePolicy().isEnabled());
        shot(u"4-off-again.png"_s);
    }
};

int main(int argc, char **argv)
{
    qputenv("QT_QPA_PLATFORM", "windows");
    QApplication app(argc, argv);
    TestZSettingsUi test;
    return QTest::qExec(&test, argc, argv);
}
#include "testzsettingsui.moc"
