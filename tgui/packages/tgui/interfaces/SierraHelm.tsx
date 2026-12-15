import { Box, Button, Flex, LabeledList, NoticeBox, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Contact = { name: string; x: number; y: number; own_ship: BooleanLike };

type Data = {
  connected: BooleanLike;
  system: string;
  size: number;
  contacts: Contact[];
  x: number;
  y: number;
  speed: number;
  thrust: number;
  propellant: number;
  engines: number;
  direction: number;
  braking: BooleanLike;
};

const compass = [
  [{ dir: 9, label: 'NW' }, { dir: 1, label: 'N' }, { dir: 5, label: 'NE' }],
  [{ dir: 8, label: 'W' }, { dir: 0, label: 'Coast' }, { dir: 4, label: 'E' }],
  [{ dir: 10, label: 'SW' }, { dir: 2, label: 'S' }, { dir: 6, label: 'SE' }],
];

export function SierraHelm() {
  const { act, data } = useBackend<Data>();
  return (
    <Window width={640} height={390}>
      <Window.Content>
        {!data.connected ? (
          <NoticeBox danger>Ship registration unavailable.</NoticeBox>
        ) : (
          <Stack fill>
            <Stack.Item grow>
              <Section fill title={data.system}>
                <Box
                  height="100%"
                  position="relative"
                  style={{
                    backgroundColor: '#0e1725',
                    backgroundImage:
                      'linear-gradient(#26394d 1px, transparent 1px), linear-gradient(90deg, #26394d 1px, transparent 1px)',
                    backgroundSize: '10% 10%',
                  }}
                >
                  {data.contacts.map(({ name, x, y, own_ship }) => (
                    <Box
                      key={name}
                      position="absolute"
                      left={(x / data.size) * 100 + '%'}
                      bottom={(y / data.size) * 100 + '%'}
                      color={own_ship ? 'good' : 'label'}
                    >
                      {own_ship ? '▲' : '◆'} {name}
                    </Box>
                  ))}
                </Box>
              </Section>
            </Stack.Item>
            <Stack.Item basis="235px">
              <Section title="Navigation">
                <LabeledList>
                  <LabeledList.Item label="Position">{data.x}, {data.y}</LabeledList.Item>
                  <LabeledList.Item label="Speed">{data.speed} cells/s</LabeledList.Item>
                  <LabeledList.Item label="Thrust">{data.thrust}</LabeledList.Item>
                  <LabeledList.Item label="Propellant">{data.propellant} mol</LabeledList.Item>
                  <LabeledList.Item label="Thrusters">{data.engines}</LabeledList.Item>
                </LabeledList>
              </Section>
              <Section title="Burn direction">
                {compass.map((row) => (
                  <Flex key={row[0].dir} mb={0.5}>
                    {row.map(({ dir, label }) => (
                      <Flex.Item key={dir} grow basis={0}>
                        <Button
                          fluid
                          textAlign="center"
                          selected={!data.braking && data.direction === dir}
                          onClick={() => dir ? act('burn', { direction: dir }) : act('coast')}
                        >
                          {label}
                        </Button>
                      </Flex.Item>
                    ))}
                  </Flex>
                ))}
                <Button fluid icon="hand" selected={data.braking} onClick={() => act('brake')}>
                  Brake
                </Button>
              </Section>
            </Stack.Item>
          </Stack>
        )}
      </Window.Content>
    </Window>
  );
}
