import React from 'react';
import { render, waitFor } from '@testing-library/react';
import Buttons from 'hbw/components/buttons.js';
import Dispatcher from 'hbw/dispatcher';
import { withDispatcherContext } from 'shared/context/dispatcher';
import { withConnectionContext } from 'shared/context/connection';
import { withTranslationContext } from 'shared/context/translation';
import { withErrorHandlingContext } from 'shared/context/error_handling';
import compose from 'shared/utils/compose';

describe('Buttons', () => {
  const renderButtons = (props) => {
    const connection = {
      request:   jest.fn().mockResolvedValue({ status: 200, json: async () => ({ buttons: [], bp_running: false }) }),
      serverURL: 'http://example.com/widget'
    };

    const ButtonsWithContext = compose(
      withDispatcherContext({ dispatcher: new Dispatcher() }),
      withConnectionContext({ connection }),
      withTranslationContext({ locale: { code: 'en' } }),
      withErrorHandlingContext()
    )(Buttons);

    render(<ButtonsWithContext entityCode="100500"
                               entityTypeCode="order"
                               entityClassCode="crm"
                               resetProcess={() => {}}
                               userExists
                               {...props} />);

    return connection.request;
  };

  test('starts an autorun process with POST', async () => {
    const request = renderButtons({ autorunProcessKey: 'support_request' });

    await waitFor(() => expect(request).toHaveBeenCalled());

    expect(request.mock.calls[0][0]).toMatchObject({
      url:    'http://example.com/widget/buttons',
      method: 'POST',
      data:   {
        entity_code:         '100500',
        entity_type:         'order',
        entity_class:        'crm',
        autorun_process_key: 'support_request'
      }
    });
  });

  test('gets the buttons with GET without autorun', async () => {
    const request = renderButtons({});

    await waitFor(() => expect(request).toHaveBeenCalled());

    const [opts] = request.mock.calls[0];
    expect(opts.method).toEqual('GET');
    expect(opts.data).not.toHaveProperty('autorun_process_key');
  });
});
