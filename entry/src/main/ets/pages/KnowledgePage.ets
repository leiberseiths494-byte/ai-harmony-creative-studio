import router from '@ohos.router';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { AppTheme } from '../common/AppTheme';
import { KnowledgeItem, KnowledgeService } from '../service/KnowledgeService';

@Entry
@Component
struct KnowledgePage {
  @State title: string = '';
  @State content: string = '';
  @State saving: boolean = false;
  @State documents: KnowledgeItem[] = [];
  private service: KnowledgeService = new KnowledgeService();

  aboutToAppear(): void {
    this.refresh();
  }

  private async refresh(): Promise<void> {
    try {
      this.documents = await this.service.list();
    } catch (error) {
      this.documents = [];
    }
  }

  private async save(): Promise<void> {
    if (!this.title.trim() || !this.content.trim() || this.saving) {
      promptAction.showToast({ message: '请填写标题和文档内容' });
      return;
    }
    this.saving = true;
    try {
      await this.service.add(this.title.trim(), this.content.trim());
      this.title = '';
      this.content = '';
      await this.refresh();
      promptAction.showToast({ message: '已加入知识库' });
    } catch (error) {
      promptAction.showToast({ message: '保存失败，请检查后端连接' });
    } finally {
      this.saving = false;
    }
  }

  private confirmDelete(item: KnowledgeItem): void {
    AlertDialog.show({
      title: '删除知识资料',
      message: '确定删除“' + item.title + '”吗？删除后 AI 将不再检索这份资料。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: '#FF6B7A',
        action: () => this.deleteDocument(item.id)
      }
    });
  }

  private async deleteDocument(documentId: number): Promise<void> {
    if (this.saving) {
      return;
    }
    this.saving = true;
    try {
      await this.service.delete(documentId);
      await this.refresh();
      promptAction.showToast({ message: '资料已删除' });
    } catch (error) {
      promptAction.showToast({ message: '删除失败，请检查后端连接' });
    } finally {
      this.saving = false;
    }
  }

  private async selectAndUpload(): Promise<void> {
    if (this.saving) {
      return;
    }
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['Excel文件|.xls,.xlsx', 'PDF文件|.pdf'];
      const viewPicker = new picker.DocumentViewPicker(context);
      const uris: string[] = await viewPicker.select(options);
      if (uris.length === 0) {
        return;
      }
      this.saving = true;
      const uri: string = uris[0];
      const lowerUri: string = uri.toLowerCase();
      const extension: string = lowerUri.includes('.pdf') ? '.pdf' :
        (lowerUri.includes('.xlsx') ? '.xlsx' : '.xls');
      const fileName: string = 'knowledge_' + Date.now().toString() + extension;
      const cachePath: string = context.cacheDir + '/' + fileName;
      const source: fileIo.File = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
      try {
        await fileIo.copyFile(source.fd, cachePath);
      } finally {
        await fileIo.close(source);
      }
      try {
        await this.service.upload(cachePath, fileName);
      } finally {
        try {
          await fileIo.unlink(cachePath);
        } catch (error) {
        }
      }
      await this.refresh();
      promptAction.showToast({ message: '文件已解析并加入知识库' });
    } catch (error) {
      promptAction.showToast({ message: '文件选择或解析失败' });
    } finally {
      this.saving = false;
    }
  }

  build() {
    Column() {
      Row() {
        Button('‹')
          .width(40).height(40).fontSize(26).fontFamily('HarmonyOS Sans').fontColor('#FFFFFF')
          .backgroundColor(Color.Transparent).onClick(() => router.back())
        Text('文件记忆')
          .layoutWeight(1).fontSize(18).fontFamily('HarmonyOS Sans').fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').textAlign(TextAlign.Center)
        Text(this.documents.length.toString() + ' 份')
          .width(48).fontSize(10).fontFamily('HarmonyOS Sans').fontColor(AppTheme.SECONDARY)
      }
      .width('100%').height(60).padding({ left: 8, right: 8 })
      .border({ width: { bottom: 1 }, color: '#192439' })

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 10 }) {
            Text('添加知识资料')
              .width('100%').fontSize(16).fontFamily('HarmonyOS Sans').fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
            Text('粘贴课程、项目或企业资料，AI 对话会优先参考这些内容。')
              .width('100%').fontSize(11).fontFamily('HarmonyOS Sans').fontColor(AppTheme.TEXT_SECONDARY)
            Button(this.saving ? '正在处理…' : '选择 Excel / PDF 文件')
              .width('100%').height(46).fontSize(13).fontFamily('HarmonyOS Sans').fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF').backgroundColor('#173247').borderRadius(14)
              .enabled(!this.saving).stateEffect(true).onClick(() => this.selectAndUpload())
            Text('支持 .xls、.xlsx（含公式与图表摘要）、文字或扫描 PDF；单文件不超过 20MB')
              .width('100%').fontSize(10).fontFamily('HarmonyOS Sans').fontColor(AppTheme.TEXT_SECONDARY)
            TextInput({ text: this.title, placeholder: '资料标题' })
              .width('100%').height(46).fontSize(13).fontColor('#FFFFFF')
              .backgroundColor('#121A2B').borderRadius(12)
              .onChange((value: string) => this.title = value)
            TextArea({ text: this.content, placeholder: '粘贴文档内容，最多 10 万字' })
              .width('100%').height(180).fontSize(13).fontColor('#FFFFFF')
              .backgroundColor('#121A2B').borderRadius(12)
              .onChange((value: string) => this.content = value)
            Button(this.saving ? '正在保存…' : '加入知识库')
              .width('100%').height(46).fontSize(14).fontFamily('HarmonyOS Sans').fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF').backgroundColor('#5865F2').borderRadius(14)
              .enabled(!this.saving).stateEffect(true).onClick(() => this.save())
          }
          .width('100%').padding(16).backgroundColor('#0E1627').borderRadius(18)

          Text('已保存资料')
            .width('100%').fontSize(16).fontFamily('HarmonyOS Sans').fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          if (this.documents.length === 0) {
            Text('暂无资料，添加后即可在 AI 对话中检索。')
              .width('100%').fontSize(12).fontFamily('HarmonyOS Sans').fontColor(AppTheme.TEXT_SECONDARY)
              .textAlign(TextAlign.Center).padding({ top: 42, bottom: 42 })
              .backgroundColor('#0E1627').borderRadius(16)
          } else {
            ForEach(this.documents, (item: KnowledgeItem) => {
              Row({ space: 10 }) {
                Column({ space: 6 }) {
                  Text(item.title)
                    .width('100%').fontSize(14).fontFamily('HarmonyOS Sans').fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(item.preview)
                    .width('100%').fontSize(11).fontFamily('HarmonyOS Sans').fontColor(AppTheme.TEXT_SECONDARY)
                    .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                Button('删除')
                  .width(52)
                  .height(34)
                  .fontSize(10)
                  .fontFamily('HarmonyOS Sans')
                  .fontColor('#FF9CA6')
                  .backgroundColor('#2A1824')
                  .borderRadius(12)
                  .enabled(!this.saving)
                  .stateEffect(true)
                  .onClick(() => this.confirmDelete(item))
              }
              .width('100%').alignItems(VerticalAlign.Center)
              .padding(14).backgroundColor('#121A2B').borderRadius(14)
            }, (item: KnowledgeItem) => item.id.toString())
          }
        }
        .width('100%').padding({ left: 16, right: 16, top: 16, bottom: 36 })
      }
      .layoutWeight(1).width('100%')
    }
    .width('100%').height('100%').backgroundColor('#040A12')
  }
}
