import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { http } from '@kit.NetworkKit';
import { ApiConfig } from '../common/ApiConfig';

export class FileExportService {
  async saveRemoteFile(
    context: common.UIAbilityContext,
    relativeUrl: string,
    fileName: string
  ): Promise<string> {
    const request: http.HttpRequest = http.createHttp();
    try {
      const response: http.HttpResponse = await request.request(
        ApiConfig.getDownloadUrl(relativeUrl),
        {
          method: http.RequestMethod.GET,
          expectDataType: http.HttpDataType.ARRAY_BUFFER,
          connectTimeout: ApiConfig.CONNECT_TIMEOUT,
          readTimeout: 120000
        }
      );
      if (response.responseCode < 200 || response.responseCode >= 300) {
        throw new Error('文件下载失败（' + response.responseCode.toString() + '）');
      }
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [fileName];
      const viewPicker = new picker.DocumentViewPicker(context);
      const uris: string[] = await viewPicker.save(options);
      if (uris.length === 0) {
        throw new Error('未选择保存位置');
      }
      const target: fileIo.File = await fileIo.open(uris[0], fileIo.OpenMode.READ_WRITE);
      try {
        await fileIo.write(target.fd, response.result as ArrayBuffer);
      } finally {
        await fileIo.close(target);
      }
      return uris[0];
    } finally {
      request.destroy();
    }
  }
}
